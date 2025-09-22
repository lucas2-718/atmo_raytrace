use wgpu::{Device, RenderPipeline};
use crate::Demo;
use crate::trace::TracePipelines;
use crate::mesh::MeshPipelines;

pub struct Pipelines {
    pub mesh_pipeline: MeshPipelines,
    pub trace_pipeline: TracePipelines,
}

impl Pipelines {
    pub fn new(demo: &Demo, screen_state: wgpu::ColorTargetState) -> Self {
        Self {
            mesh_pipeline: MeshPipelines::new(&demo.state.device,screen_state.clone()),
            trace_pipeline: TracePipelines::new(&demo.state.device,screen_state.clone()),
        }
    }
}