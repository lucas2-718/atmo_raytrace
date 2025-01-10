use wgpu::{Device, RenderPipeline};
use crate::Game;
use crate::trace::TracePipelines;
use crate::mesh::MeshPipelines;
use crate::planartrace::VoxelPipelines;

pub struct Pipelines {
    pub mesh_pipeline: MeshPipelines,
    pub trace_pipeline: TracePipelines,
    pub voxel_pipeline: VoxelPipelines,
}

impl Pipelines {
    pub fn new(game: &Game, screen_state: wgpu::ColorTargetState) -> Self {
        Self {
            mesh_pipeline: MeshPipelines::new(&game.state.device,screen_state.clone()),
            trace_pipeline: TracePipelines::new(&game.state.device,screen_state.clone()),
            voxel_pipeline: VoxelPipelines::new(&game.state.device,screen_state),
        }
    }
}