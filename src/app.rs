use std::sync::Arc;
use wgpu::{Adapter, CommandEncoder, Device, Id, Instance, MemoryHints, PresentMode, Queue, Surface, SurfaceCapabilities, SurfaceTexture, TextureView};
use winit::application::ApplicationHandler;
use winit::dpi::{PhysicalPosition, PhysicalSize};
use winit::event::{DeviceEvent, DeviceId, ElementState, KeyEvent, MouseScrollDelta, WindowEvent};
use winit::event_loop::{ActiveEventLoop, EventLoop};
use winit::window::{CursorGrabMode, Window, WindowId};

pub fn main_loop<T: App>() {
    env_logger::init();
    let event_loop = EventLoop::new().unwrap();

    let mut window_state: StateApplication<T> = StateApplication::new();
    let _ = event_loop.run_app(&mut window_state);
}

struct StateApplication<T: App> {
    state: Option<T>,
    sized_correct: bool
}

impl<T: App> StateApplication<T> {
    pub fn new() -> Self {
        Self {
            state: None,
            sized_correct: true,
        }
    }
}

pub trait App {
    fn new(window: Window) -> Self;
    fn window(&self) -> &Window;
    fn resize(&mut self, physical_size: PhysicalSize<u32>);
    fn render(&mut self);
    fn key(&mut self, key_event: KeyEvent) -> Option<KeyEvent> {Some(key_event)}
    fn mouse_move(&mut self, delta: (f64, f64)) {}
    fn mouse(&mut self, state: ElementState) {}
    fn mouse_wheel(&mut self, delta: (f64, f64)) {}
}

impl<T: App> ApplicationHandler for StateApplication<T>{
    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        let window = event_loop.create_window(Window::default_attributes().with_title("Hello!")).unwrap();
        self.state = Some(T::new(window));
    }

    fn window_event(&mut self, event_loop: &ActiveEventLoop, window_id: WindowId, event: WindowEvent) {
        let window = self.state.as_ref().unwrap().window();

        if window.id() == window_id {
            match event {
                WindowEvent::CloseRequested => {
                    event_loop.exit();
                }
                WindowEvent::Resized(physical_size) => {
                    if (physical_size.width==0)|(physical_size.height==0) {self.sized_correct = false;}
                    else {
                        self.state.as_mut().unwrap().resize(physical_size);
                        self.sized_correct = true;
                    }
                }
                WindowEvent::RedrawRequested => {
                    if self.sized_correct {self.state.as_mut().unwrap().render();}
                }
                WindowEvent::KeyboardInput {event,..} => {
                    self.state.as_mut().unwrap().key(event);
                }
                WindowEvent::MouseInput {state,..} => {
                    self.state.as_mut().unwrap().mouse(state)
                }
                _ => {}
            }
        }
    }
    fn device_event(&mut self, event_loop: &ActiveEventLoop, device_id: DeviceId, event: DeviceEvent) {
        let window = self.state.as_ref().unwrap().window();
        if window.has_focus() {
            match event {
                DeviceEvent::MouseMotion { delta } => {
                    self.state.as_mut().unwrap().mouse_move(delta);
                }
                DeviceEvent::MouseWheel {delta} => {
                    self.state.as_mut().unwrap().mouse_wheel(match delta {
                        MouseScrollDelta::LineDelta(x,y) => {(x as f64,y as f64)},
                        MouseScrollDelta::PixelDelta(PhysicalPosition{x,y}) => {(x, y)}
                    });
                }
                _ => {}
            }
        }
    }

    fn about_to_wait(&mut self, _event_loop: &ActiveEventLoop) {
        let window = self.state.as_ref().unwrap().window();
        window.request_redraw();
    }
}

pub struct State<'a> {
    pub surface: Surface<'a>,
    pub device: Device,
    pub queue: Queue,
    pub config: wgpu::SurfaceConfiguration,

    size: PhysicalSize<u32>,
    window: Arc<Window>,
}

impl<'a> State<'a> {

    fn create_surface_config(size: PhysicalSize<u32>, capabilities: SurfaceCapabilities) -> wgpu::SurfaceConfiguration {
        let surface_format = capabilities.formats.iter()
            .find(|f| f.is_srgb())
            .copied()
            .unwrap_or(capabilities.formats[0]);

        wgpu::SurfaceConfiguration {
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT,
            format: surface_format,
            width: size.width,
            height: size.height,
            present_mode: PresentMode::AutoNoVsync,
            alpha_mode: capabilities.alpha_modes[0],
            view_formats: vec![],
            desired_maximum_frame_latency: 2,
        }
    }

    fn create_device(adapter: &Adapter) -> (Device, Queue) {
        futures::executor::block_on(adapter.request_device(
            &wgpu::DeviceDescriptor {
                required_features: wgpu::Features::empty(),
                required_limits: wgpu::Limits::default(),
                label: None,
                memory_hints: MemoryHints::Performance,
            },
            None
        )).unwrap()
    }

    fn create_adapter(instance: Instance, surface: &Surface) -> Adapter {
        futures::executor::block_on(instance.request_adapter(
            &wgpu::RequestAdapterOptions {
                power_preference: wgpu::PowerPreference::default(),
                compatible_surface: Some(&surface),
                force_fallback_adapter: false,
            }
        )).unwrap()
    }

    fn create_gpu_instance() -> Instance {
        Instance::new(wgpu::InstanceDescriptor {
            backends: wgpu::Backends::PRIMARY,
            ..Default::default()
        })
    }


    pub fn get_texture(&self) -> SurfaceTexture {
        self.surface.get_current_texture().unwrap()
    }

    pub fn create_encoder(&self, name: &str) -> CommandEncoder {
        self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor {
            label: Some(name),
        })
    }

    pub fn submit_encoder(&self, command_encoder: CommandEncoder) {
        self.queue.submit(std::iter::once(command_encoder.finish()));
    }

    pub fn grab_cursor(&mut self) {
        self.window.set_cursor_visible(false);
        self.window.set_cursor_grab(CursorGrabMode::Confined).unwrap();
    }

    pub fn release_cursor(&mut self) {
        self.window.set_cursor_visible(true);
        self.window.set_cursor_grab(CursorGrabMode::None).unwrap();
    }
}

impl<'a> App for State<'a> {
    fn new (window: Window) -> Self {
        let window_arc = Arc::new(window);
        let size = window_arc.inner_size();
        let instance = Self::create_gpu_instance();
        let surface = instance.create_surface(window_arc.clone()).unwrap();
        let adapter = Self::create_adapter(instance, &surface);
        let (device, queue) = Self::create_device(&adapter);
        let surface_caps = surface.get_capabilities(&adapter);
        let config = Self::create_surface_config(size, surface_caps);
        surface.configure(&device, &config);

        Self {
            surface,
            device,
            queue,
            config,
            size,
            window: window_arc,
        }
    }
    fn resize(&mut self, new_size: PhysicalSize<u32>) {
        if (new_size.width==0)|(new_size.height==0) {return}
        self.size = new_size;

        self.config.width = new_size.width;
        self.config.height = new_size.height;

        self.surface.configure(&self.device, &self.config);

        println!("Resized to {:?} from state!", new_size);
    }
    fn window(&self) -> &Window {
        &self.window
    }

    fn key(&mut self,key: KeyEvent) -> Option<KeyEvent> {
        Some(key)
    }
    fn render(&mut self) {} //not much to do in a simple state struct
}