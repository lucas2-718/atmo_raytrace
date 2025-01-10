#debug trace.wgsl

struct VertexOutput {
    @builtin(position) clip_position: vec4<f32>,
    @location(0) frag_coord: vec2<f32>,
}

struct CameraUniform {
    view_proj: mat4x4<f32>,
    inverse_view_proj: mat4x4<f32>,
    proj: mat4x4<f32>,
    inverse_proj: mat4x4<f32>,
    view: mat4x4<f32>,
    inverse_view: mat4x4<f32>,
    aspect_ratio: f32,
    fovtan: f32,
    frame: u32,
    time_ms: u32,
};

@vertex
fn vs_main(
    @builtin(vertex_index) in_vertex_index: u32,
) -> VertexOutput {
    var out: VertexOutput;
    if (in_vertex_index == 0) {out.frag_coord = vec2<f32>(-1.0,-1.0);}
    if (in_vertex_index == 1) {out.frag_coord = vec2<f32>(3.0,-1.0);}
    if (in_vertex_index == 2) {out.frag_coord = vec2<f32>(-1.0,3.0);}
    out.clip_position = vec4<f32>(out.frag_coord,0.0,1.0);
    return out;
}

fn g(x: f32, mu: f32, t12h: f32, t22h: f32) -> f32 {
    let diffsqr = (x-mu)*(x-mu);
    if (x<mu) {
        return exp(-t12h*diffsqr);
    }
    else {
        return exp(-t22h*diffsqr);
    }
}

fn cieX(wv: f32) -> f32 {
    return 1.056*g(wv,599.8,0.00034848,0.000521645)+0.362*g(wv,442.0,0.00194688,0.00069938)+-0.065*g(wv,501.1,0.000226845,0.00072962);
}

fn cieY(wv: f32) -> f32 {
    return 0.821*g(wv,568.8,0.000226845,0.000305045)+0.286*g(wv,530.9,0.001878845,0.00051842);
}

fn cieZ(wv: f32) -> f32 {
    return 1.217*g(wv,437.0,0.003570125,0.00038642)+0.681*g(wv,459.0,0.000741125,0.002628125);
}

fn cieXYZ(wv: f32) -> vec3<f32> {
    return vec3<f32>(cieX(wv),cieY(wv),cieZ(wv));
}

const XYZtoRGB = mat3x3(3.240969941904523, -1.537383177570094, -0.498610760293003,
                        -0.969243636280880, 1.875967501507721, 0.041555057407176,
                        0.055630079696994, -0.203976958888977, 1.056971514242879);

fn wavelengthRGB(wv: f32) -> vec3<f32> {
    return cieXYZ(wv)*XYZtoRGB;
}

@group(0) @binding(0) // 1.
var<uniform> camera: CameraUniform;



//from https://www.reedbeta.com/blog/hash-functions-for-gpu-rendering/
fn pcg_hash(input: u32) -> u32
{
    let state = input * 747796405u + 2891336453u;
    let word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}


fn init_rng_2u32(a: u32, b: u32) {
    rng_state = pcg_hash(a^pcg_hash(b));
}

fn init_rng_3u32(a: u32, b: u32, c: u32) {
    rng_state = pcg_hash(a^pcg_hash(b^pcg_hash(c)));
}

fn init_rng_v2f32(a: vec2<f32>) {
    init_rng_2u32(bitcast<u32>(a.x),bitcast<u32>(a.y));
}

fn init_rng_u32v2f32(a: u32, b: vec2<f32>) {
    init_rng_3u32(bitcast<u32>(b.x),bitcast<u32>(b.y),a);
}


//from https://www.reedbeta.com/blog/quick-and-easy-gpu-random-numbers-in-d3d11/
var<private> rng_state: u32 = 0;
fn rand_u32() -> u32 {
    rng_state ^= (rng_state << 13);
    rng_state ^= (rng_state >> 17);
    rng_state ^= (rng_state << 5);
    return rng_state;
}

const inv_u32_max = 0x1p-32;

fn rand_f32() -> f32 {
    return f32(rand_u32())*inv_u32_max;
}

const inv_u32_max_log = log(inv_u32_max);

fn rand_f32_expdist() -> f32 {
    return -(inv_u32_max_log+log(f32(rand_u32())+1));
}

fn rand_v2f32() -> vec2<f32> {
    return vec2<f32>(rand_f32(),rand_f32());
}

fn rand_v3f32() -> vec3<f32> {
    return vec3<f32>(rand_f32(),rand_f32(),rand_f32());
}

fn rand_v4f32() -> vec4<f32> {
    return vec4<f32>(rand_f32(),rand_f32(),rand_f32(),rand_f32());
}

fn rand_v2f32_gaussian() -> vec2<f32> {
    let u = 6.28318531*rand_f32();
    let a = sqrt(2.0*rand_f32_expdist());
    return vec2<f32>(sin(u),cos(u))*a;
}

fn rand_v4f32_gaussian() -> vec4<f32> {
    return vec4<f32>(rand_v2f32_gaussian(),rand_v2f32_gaussian());
}

fn rand_norm_v3f32() -> vec3<f32> {
    return normalize(rand_v4f32_gaussian().xyz);
}


fn fs_main_real(in: VertexOutput) -> vec4<f32> {
    let time = f32(camera.time_ms%6283)*0.001;

    init_rng_u32v2f32(camera.frame,in.frag_coord);


    var out_color = vec4<f32>(sin(time),cos(time),0.0,1.0);
    return vec4<f32>(pow(out_color.xyz/out_color.w,vec3<f32>(0.4545)), 1.0);
}

@fragment
fn fs_main(in: VertexOutput) -> @location(0) vec4<f32> {
    return fs_main_real(in);
}