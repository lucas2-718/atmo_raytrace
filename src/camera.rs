use cgmath::{InnerSpace, Matrix3, Matrix4, Point3, SquareMatrix, Vector3, Vector4};
use wgpu::{Queue, RenderPass};
use wgpu::naga::SwitchValue::Default;
use wgpu::util::DeviceExt;
use winit::event::{ElementState, KeyEvent};
use winit::keyboard::{KeyCode, PhysicalKey};

pub struct Camera {
    pub pos: Point3<f64>,
    pub dir: Vector3<f64>,
    pub up: Vector3<f64>,
    pub aspect: f64,
    pub fovy: f64,
    pub znear: f64,
    pub zfar: f64,
    pub camera_bg: wgpu::BindGroup,
    pub camera_uniforms: CameraUniforms,
    pub camera_buffer: wgpu::Buffer,
}

pub fn get_camera_bgl(device: &wgpu::Device) -> wgpu::BindGroupLayout {
    device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
        entries: &[
            wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::VERTEX_FRAGMENT,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            }
        ],
        label: Some("camera_bind_group_layout"),
    })
}

pub const OPENGL_TO_WGPU_MATRIX: cgmath::Matrix4<f64> = cgmath::Matrix4::new(
    1.0, 0.0, 0.0, 0.0,
    0.0, 1.0, 0.0, 0.0,
    0.0, 0.0, 0.5, 0.5,
    0.0, 0.0, 0.0, 1.0,
);

impl Camera {
    pub fn new(device: &wgpu::Device, pos: Point3<f64>, dir: Vector3<f64>, aspect: f64) -> Self {
        let camera_uniforms = CameraUniforms::new();
        let camera_buffer = device.create_buffer_init(
            &wgpu::util::BufferInitDescriptor {
                label: Some("Camera Buffer"),
                contents: bytemuck::cast_slice(&[camera_uniforms]),
                usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            }
        );
        let camera_bgl = get_camera_bgl(device);
        let camera_bg  = device.create_bind_group(&wgpu::BindGroupDescriptor {
            layout: &camera_bgl,
            entries: &[
                wgpu::BindGroupEntry {
                    binding: 0,
                    resource: camera_buffer.as_entire_binding(),
                }
            ],
            label: Some("camera_bind_group"),
        });
        Self {
            pos,
            dir,
            up: Vector3::unit_y(),
            aspect,
            fovy: 110.0,
            znear: 0.01,
            zfar: 10000.0,
            camera_bg,
            camera_buffer,
            camera_uniforms,
        }
    }
    fn view_matrix(&self) -> cgmath::Matrix4<f64> {
        cgmath::Matrix4::look_to_rh(self.pos, self.dir, self.up)
    }
    fn view_matrix_3(&self) -> cgmath::Matrix3<f64> {
        cgmath::Matrix3::look_to_rh(self.dir,self.up)
    }
    fn projection_matrix(&self) -> cgmath::Matrix4<f64> {
        OPENGL_TO_WGPU_MATRIX * cgmath::perspective(cgmath::Deg(self.fovy), self.aspect, self.znear, self.zfar)
    }
    fn build_view_projection_matrix(&self) -> cgmath::Matrix4<f64> {
        self.projection_matrix() * self.view_matrix()
    }

    pub fn update_uniforms(&mut self, queue: &Queue) {
        let pm = self.projection_matrix();
        let vm = self.view_matrix();
        let vpm = pm*vm;
        self.camera_uniforms.aspect_ratio = self.aspect as f32;
        self.camera_uniforms.fovtan = (self.fovy*0.00872664626).tan() as f32;
        self.camera_uniforms.view_proj = as_wgpu_matrix(vpm);
        self.camera_uniforms.frame+=1;
        if let Some(ivpm) = vpm.invert() {
            self.camera_uniforms.inverse_view_proj = as_wgpu_matrix(ivpm);
        }
        self.camera_uniforms.proj = as_wgpu_matrix(pm);
        if let Some(ipm) = pm.invert() {
            self.camera_uniforms.inverse_proj = as_wgpu_matrix(pm);
        }
        self.camera_uniforms.view = as_wgpu_matrix(vm);
        if let Some(ivm) = vm.invert() {
            self.camera_uniforms.inverse_view = as_wgpu_matrix(ivm);
        }
        self.camera_uniforms.time_ms = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_millis() as u32;
        queue.write_buffer(&self.camera_buffer,0,bytemuck::cast_slice(&[self.camera_uniforms]));
    }
    pub fn bind_group(&mut self, pass: &mut RenderPass, index: u32) {
        pass.set_bind_group(index, &self.camera_bg, &[]);
    }
}

fn as_wgpu_matrix(m4: Matrix4<f64>) -> [[f32; 4]; 4] {
    let m4f64: [[f64; 4]; 4] = m4.into();
    m4f64.map(|a|{a.map(|b|{b as f32})})
}



#[repr(C)]
// This is so we can store this in a buffer
#[derive(Debug, Copy, Clone, bytemuck::Pod, bytemuck::Zeroable)]
struct CameraUniforms {
    view_proj: [[f32; 4]; 4],
    inverse_view_proj: [[f32; 4]; 4],
    proj: [[f32; 4]; 4],
    inverse_proj: [[f32; 4]; 4],
    view: [[f32; 4]; 4],
    inverse_view: [[f32; 4]; 4],
    aspect_ratio: f32,
    fovtan: f32,
    frame: u32,
    time_ms: u32,
}

impl CameraUniforms {
    fn new() -> Self {
        Self {
            view_proj: [[0.0; 4]; 4],
            inverse_view_proj: [[0.0; 4]; 4],
            proj: [[0.0; 4]; 4],
            inverse_proj: [[0.0; 4]; 4],
            view: [[0.0; 4]; 4],
            inverse_view: [[0.0; 4]; 4],
            aspect_ratio: 0.0,
            fovtan: 0.0,
            frame: 0,
            time_ms: std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_millis() as u32
        }
    }
}

pub struct CameraController {
    speed: f64,
    look_speed: f64,
    fwd: bool,
    back: bool,
    left: bool,
    right: bool,
    up: bool,
    down: bool,
    zoom_in: bool,
    zoom_out: bool,
}

impl CameraController {
    pub fn new() -> Self {
        Self {
            speed: 1.0,
            look_speed: 0.001,
            fwd: false, //values indicating whether the forward/back/... keys are pressed
            back: false,
            left: false,
            right: false,
            up: false,
            down: false,
            zoom_in: false,
            zoom_out: false,
        }
    }
    pub fn key(&mut self, key_event: &KeyEvent) {
        let sc: bool = match key_event.state {ElementState::Pressed => true, _ => false};
        let mut temp: bool = false;
        match key_event.physical_key {
            PhysicalKey::Code(kc) => {
                *match kc { //create a reference to the self member intended to be changed
                    KeyCode::KeyW => &mut self.fwd,
                    KeyCode::KeyS => &mut self.back,
                    KeyCode::KeyA => &mut self.left,
                    KeyCode::KeyD => &mut self.right,
                    KeyCode::Space => &mut self.up,
                    KeyCode::ShiftLeft => &mut self.down,
                    KeyCode::BracketLeft => &mut self.zoom_in,
                    KeyCode::BracketRight => &mut self.zoom_out,
                    _ => &mut temp,
                } = sc; //set it to the key state
            },
            _ => {}
        }
    }
    pub fn update_camera(&self, camera: &mut Camera, dt: f64) {
        camera.fovy *= ((self.zoom_out as u8 as f64 - self.zoom_in as u8 as f64) * dt).exp();
        if camera.fovy >= 110.0 {camera.fovy = 110.0;}
        if camera.fovy < 0.001 {camera.fovy = 0.001;}
        let delta = -Vector4::new(self.right as u8 as f64-self.left as u8 as f64,self.up as u8 as f64-self.down as u8 as f64,self.fwd as u8 as f64-self.back as u8 as f64,0.0); //create motion vector
        if let Some(ivp) = camera.view_matrix().invert() {
            let delta = ivp * delta; //rotate motion vector into absolute coordinates
            let delta = Vector3::new(delta.x,delta.y,delta.z); //project vector onto vec3
            camera.pos += delta * self.speed * dt; //move position by distance travelled
        }
    }
    pub fn mouse_move(&self, camera: &mut Camera, delta: (f64, f64)) {
        let delta = Vector4::new(-delta.0 * self.look_speed, delta.1 * self.look_speed,0.0, 0.0); //find the view deltas
        if let Some(ivp) = camera.view_matrix().invert() {
            let delta = ivp * delta; //convert to absolute
            let delta = Vector3::new(delta.x,delta.y,delta.z);
            camera.dir = (camera.dir+delta*(camera.fovy*0.00872664626).tan()).normalize(); //modify the forward vector
            camera.up = (camera.up-camera.dir*camera.up.dot(camera.dir)).normalize(); //make the up vector orthogonal
        }
    }

    pub fn modify_speed(&mut self, delta: f64) {
        self.speed *= (delta*0.3).exp(); //exponential speed change
    }
}