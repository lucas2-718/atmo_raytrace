use std::marker::PhantomData;
use bytemuck::{Pod, Zeroable};
use wgpu::{BufferSlice, Device};
use wgpu::core::id::markers::Queue;
use wgpu::util::DeviceExt;

pub struct Buffer<T: Pod + Zeroable> {
    buffer: wgpu::Buffer,
    len: u32,
    pd: PhantomData<T>,
}

impl<T: Pod + Zeroable> Buffer<T> {
    pub fn new(device: &Device, values: &[T], usage: wgpu::BufferUsages) -> Self {
        Self {
            pd: PhantomData::default(),
            buffer: device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: Some("Generic buffer"),
                contents: bytemuck::cast_slice(values),
                usage,
            }),
            len: values.len() as u32,
        }
    }
    pub fn buf(&self) -> &wgpu::Buffer {
        &self.buffer
    }
    pub fn all(&self) -> BufferSlice {
        self.buffer.slice(..)
    }
    pub fn len(&self) -> u32 {
        self.len
    }
    /*
    fn write(&self,queue: &Queue, offset: u64, data: &[T]) {
        queue.write_buffer(&self.buffer,offset,bytemuck::cast_slice(data));
    }*/
}