

use futures::executor;
use wgpu::{BufferAddress, Color, ColorTargetState, CommandEncoder, Device, Error, ErrorFilter, MultisampleState, PipelineLayout, RenderPass, RenderPipeline, ShaderModule, SurfaceConfiguration, TextureView, VertexAttribute, VertexBufferLayout, VertexStepMode};
use wgpu::BindGroupLayout;
use crate::wgsl;

pub fn load_shader(device: &Device, label: &str, path: &str) -> Result<ShaderModule,Error> {
    let code = wgsl::load_file(path);
    create_shader(device, label, &code)
}

pub fn create_shader(device: &Device, label: &str, code: &str) -> Result<ShaderModule,Error> {
    let code = wgsl::GenericsCode::new(code.to_string()).compile();
    device.push_error_scope(ErrorFilter::Validation);
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some(label),
        source: wgpu::ShaderSource::Wgsl((&code).into()),
    });
    match executor::block_on(device.pop_error_scope()) {
        Some(e) => {println!("{}",e); Err(e)},
        None => Ok(shader),
    }
}


pub fn vfrp(device: &Device, shader: Option<ShaderModule>, label: &str, render_pipeline_layout: &PipelineLayout, vbuffers: &[VertexBufferLayout], fbuffers: &[Option<ColorTargetState>]) -> Option<RenderPipeline> {
    if let Some(shader) = shader {
        Some(device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("Render Pipeline"),
            layout: Some(render_pipeline_layout),
            vertex: wgpu::VertexState {
                module: &shader,
                entry_point: Some("vs_main"),
                buffers: vbuffers,
                compilation_options: wgpu::PipelineCompilationOptions::default(),
            },
            fragment: Some(wgpu::FragmentState {
                module: &shader,
                entry_point: Some("fs_main"),
                targets: fbuffers,
                compilation_options: wgpu::PipelineCompilationOptions::default(),
            }),
            primitive: wgpu::PrimitiveState {
                topology: wgpu::PrimitiveTopology::TriangleList,
                strip_index_format: None,
                front_face: wgpu::FrontFace::Ccw,
                cull_mode: Some(wgpu::Face::Back),
                polygon_mode: wgpu::PolygonMode::Fill,
                unclipped_depth: false,
                conservative: false,
            },
            depth_stencil: None,
            multisample: MultisampleState { count: 1, mask: !0, alpha_to_coverage_enabled: false },
            multiview: None,
            cache: None,
        }))
    } else {None}
}

pub fn draw_use<T: FnOnce(&mut RenderPass)>(pipeline: &Option<RenderPipeline>, pass: &mut RenderPass, draw: T) {
    if let Some(rp) = pipeline {
        pass.set_pipeline(rp);
        draw(pass);
    }
}


