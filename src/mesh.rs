use std::marker::PhantomData;
use bytemuck::{Pod, Zeroable};
use wgpu::{BufferSlice, Device, RenderPass, RenderPipeline, VertexBufferLayout};
use wgpu::util::DeviceExt;
use super::buffer::Buffer;

#[repr(C)]
#[derive(Copy,Clone,Debug,Pod,Zeroable)]
pub struct Vertex {
    pub pos: [f32; 3],
    pub clr: [f32; 3],
}





impl Vertex {
    fn desc() -> VertexBufferLayout<'static> {
        wgpu::VertexBufferLayout {
            array_stride: std::mem::size_of::<Vertex>() as wgpu::BufferAddress,
            step_mode: wgpu::VertexStepMode::Vertex,
            attributes: &[
                wgpu::VertexAttribute {
                    offset: 0,
                    shader_location: 0,
                    format: wgpu::VertexFormat::Float32x3,
                },
                wgpu::VertexAttribute {
                    offset: std::mem::size_of::<[f32; 3]>() as wgpu::BufferAddress,
                    shader_location: 1,
                    format: wgpu::VertexFormat::Float32x3,
                }
            ]
        }
    }
}




pub struct Mesh {
    vertex_buffer: Buffer<Vertex>,
    index_buffer: Buffer<u32>,
}

impl Mesh {
    pub fn from_components(vertex_buffer: Buffer<Vertex>, index_buffer: Buffer<u32>) -> Self {
        Self {
            vertex_buffer,
            index_buffer,
        }
    }
    pub fn new(device: &Device, vertices: &[Vertex], indices: &[u32]) -> Self {
        Self::from_components(Buffer::new(device,vertices,wgpu::BufferUsages::VERTEX),Buffer::new(device,indices,wgpu::BufferUsages::INDEX))
    }
    pub fn draw(&self, pass: &mut RenderPass) {
        pass.set_vertex_buffer(0,self.vertex_buffer.all());
        pass.set_index_buffer(self.index_buffer.all(), wgpu::IndexFormat::Uint32);
        pass.draw_indexed(0..self.index_buffer.len(), 0, 0..1);
    }
}

pub struct MeshPipelines {
    pub basic: Option<RenderPipeline>,
}

impl MeshPipelines {
    pub fn new(device: &Device, screen_state: wgpu::ColorTargetState) -> Self {
        let render_pipeline_layout =
            device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
                label: Some("Mesh Pipeline Layout"),
                bind_group_layouts: &[],
                push_constant_ranges: &[],
            });
        Self {
            basic: super::shaders::vfrp(device,super::shaders::create_shader(device,"mesh shader",include_str!("shaders/mesh.wgsl")).ok(),"basic mesh pipeline",&render_pipeline_layout,&[Vertex::desc()],&[Some(screen_state)])
        }
    }
}