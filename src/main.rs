mod shaders;
mod app;
mod pipelines;
mod mesh;
mod trace;
mod buffer;
mod camera;
mod wgsl;
//mod planartrace;

use std::time::SystemTime;
use cgmath::{Point3, Vector3};
use winit::window::Window;
use wgpu::{CommandEncoder, RenderPipeline, TextureView, TextureViewDescriptor};
use winit::dpi::PhysicalSize;
use winit::event::{ElementState, KeyEvent};
use winit::keyboard::{KeyCode, PhysicalKey};
use app::*;
use crate::camera::{Camera, CameraController};
use crate::mesh::*;
use crate::pipelines::Pipelines;





pub struct Demo<'a> {
    state: State<'a>,
    pipelines: Option<Pipelines>,
    camera: Camera,
    camera_controller: CameraController,
    latest_frame: SystemTime,
    cursor_grab: bool,
    screen_state: wgpu::ColorTargetState,
}

impl<'a> App for Demo<'a> {
    fn new(window: Window) -> Self {
        let state = State::new(window);
        let screen_state = wgpu::ColorTargetState { // 4.
            format: state.config.format,
            blend: Some(wgpu::BlendState::REPLACE),
            write_mask: wgpu::ColorWrites::ALL,
        };
        let camera = Camera::new(&state.device,Point3::new(3.0,3.0, 3.0), Vector3::new(1.0,0.0, 0.0), state.config.width as f64 / state.config.height as f64);
        let mut demo = Demo {
            pipelines: None,
            state,
            camera,
            camera_controller: CameraController::new(),
            latest_frame: SystemTime::now(),
            cursor_grab: true,
            screen_state,
        };
        let pipelines = Pipelines::new(&demo,demo.screen_state.clone());
        demo.pipelines = Some(pipelines);
        demo
    }
    fn render(&mut self) {
        let current = SystemTime::now();
        let dt = current.duration_since(self.latest_frame);
        print!("{:?}                   \r",dt);
        let dt = match dt {
            Ok(duration) => duration.as_secs_f64(),
            _ => 0.0,
        };
        self.latest_frame = current;
        self.camera_controller.update_camera(&mut self.camera,dt);
        self.camera.update_uniforms(&self.state.queue);
        let output = self.state.get_texture();
        let screen = output.texture.create_view(&TextureViewDescriptor::default());
        let mut encoder = self.state.create_encoder("Render Encoder");
        let mut render_pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
            label: Some("Render Pass"),
            color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                view: &screen,
                resolve_target: None,
                ops: wgpu::Operations {
                    load: wgpu::LoadOp::Clear(wgpu::Color {
                        r: 1.0,
                        g: 0.2,
                        b: 0.3,
                        a: 1.0,
                    }),
                    store: wgpu::StoreOp::Store,
                }
            })],
            depth_stencil_attachment: None,
            occlusion_query_set: None,
            timestamp_writes: None,
        });


        shaders::draw_use(&self.pipelines.as_ref().unwrap().trace_pipeline.basic, &mut render_pass, |pass|{
            self.camera.bind_group(pass,0);
            pass.draw(0..3,0..1);
        });

        drop(render_pass);

        self.state.submit_encoder(encoder);
        output.present();
    }
    fn resize(&mut self, size: PhysicalSize<u32>) {
        self.state.resize(size);
        self.camera.aspect = self.state.config.width as f64 / self.state.config.height as f64;
    }
    fn window(&self) -> &Window {
        self.state.window()
    }
    fn key(&mut self, key_event: KeyEvent) -> Option<KeyEvent>{
        match key_event.physical_key {
            PhysicalKey::Code(kc) => {
                match kc {
                    KeyCode::Escape => {self.state.release_cursor(); self.cursor_grab = true;},
                    KeyCode::Tab => {self.pipelines = Some(Pipelines::new(&self,self.screen_state.clone()))}
                    _ => {}
                }
            }
            _ => {}
        }
        self.camera_controller.key(&key_event);
        self.state.key(key_event)
    }
    fn mouse_move(&mut self, delta: (f64, f64)) {
        if !self.cursor_grab {
            self.camera_controller.mouse_move(&mut self.camera, (delta.0, delta.1));
        }
        self.state.mouse_move(delta);
    }
    fn mouse(&mut self, state: ElementState) {
        if self.cursor_grab&(state==ElementState::Pressed) {
            self.state.grab_cursor();
            self.cursor_grab = false;
        }
    }
    fn mouse_wheel(&mut self, delta: (f64, f64)) {
        self.camera_controller.modify_speed(delta.1);
    }
}

fn main() {
    main_loop::<Demo>();
}