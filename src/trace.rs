use wgpu::{BindGroupLayout, Device, RenderPipeline};
use super::buffer::Buffer;

pub struct TracePipelines {
    pub basic: Option<RenderPipeline>
}

impl TracePipelines {
    pub fn new(device: &Device, screen_state: wgpu::ColorTargetState) -> Self {
        let render_pipeline_layout =
            device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
                label: Some("Trace Pipeline Layout"),
                bind_group_layouts: &[&crate::camera::get_camera_bgl(device)],
                push_constant_ranges: &[],
            });
        Self {
            basic: super::shaders::vfrp(device,super::shaders::create_shader(device,"trace shader",include_str!("shaders/trace.wgsl")).ok(),"basic trace pipeline",&render_pipeline_layout,&[],&[Some(screen_state)])
        }
    }
}