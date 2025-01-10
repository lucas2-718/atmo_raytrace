use std::cell::RefCell;
use std::collections::VecDeque;
use std::marker::PhantomData;
use std::num::NonZeroU32;
use std::rc::Rc;
use wgpu::{BindGroupLayout, BufferAddress, Device, RenderPass, RenderPipeline, VertexBufferLayout};
use wgpu::core::id::markers::Queue;
use winit::dpi::Position;
use crate::mesh::Vertex;
use crate::camera;
use super::buffer::Buffer;


#[repr(C)]
#[derive(Debug, Copy, Clone, bytemuck::Pod, bytemuck::Zeroable, Default)]
struct Element {
    xf: f32,
    yf: f32,
    zf: f32,
    sc: f32,
    upref: u32,
    downref: u32, //downref points to a size 2 tuple of upper/lower
}


pub struct ObjectPipelines {
    pub basic: Option<RenderPipeline>,
}

pub fn get_element_bgl(device: &wgpu::Device) -> wgpu::BindGroupLayout {
    device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
        entries: &[
            wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::VERTEX_FRAGMENT,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            }
        ],
        label: Some("element_bind_group_layout"),
    })
}


impl ObjectPipelines {
    pub fn new(device: &Device, screen_state: wgpu::ColorTargetState) -> Self {
        let render_pipeline_layout =
            device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
                label: Some("Mesh Pipeline Layout"),
                bind_group_layouts: &[&camera::get_camera_bgl(device),&get_element_bgl(device)],
                push_constant_ranges: &[],
            });
        Self {
            basic: super::shaders::vfrp(device,super::shaders::create_shader(device,"voxel shader",include_str!("shaders/voxel.wgsl")).ok(),"basic voxel pipeline",&render_pipeline_layout,&[],&[Some(screen_state)])
        }
    }
}

struct PlanarElementBuffer {
    data: Buffer<Element>,
}

impl PlanarElementBuffer {
    fn new(device: &Device, data: impl Iterator<Item=Element>) -> Self {
        Self {
            data: Buffer::new(device, &data.collect(), wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST)
        }
    }
}