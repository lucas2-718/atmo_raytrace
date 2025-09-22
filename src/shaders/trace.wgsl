#debug trace.wgsl

#include shaders/gaussians.wgsl
#include shaders/noise.wgsl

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

struct FullSampler {
    data: vec3<f32>,
    index: u32,
}
const UniformSampler = FullSampler(vec3<f32>(0),0);
fn fromDiffuseSampler(smp: DiffuseSampler) -> FullSampler {
    return FullSampler(smp.normal,1);
}
fn sampleFullSampler(smp: FullSampler, in_dir: vec3<f32>) -> vec3<f32> {
    if (smp.index==1) {return sampleDiffuseSampler(DiffuseSampler(smp.data),in_dir);}
    return sampleUniformSampler(in_dir);
}
fn applyFullSampler(smp: FullSampler, in_dir: vec3<f32>, out_dir: vec3<f32>) -> f32 {
    if (smp.index==1) {return applyDiffuseSampler(DiffuseSampler(smp.data),in_dir,out_dir);}
    return applyUniformSampler(in_dir,out_dir);
}



fn sampleUniformSampler(in_dir: vec3<f32>) -> vec3<f32> {
    return normalize(rand_v4f32_gaussian().xyz);
}
fn applyUniformSampler(in_dir: vec3<f32>, out_dir: vec3<f32>) -> f32 {
    return 0.0795774715; // 1/4pi
}

struct DiffuseSampler {normal: vec3<f32>}
fn sampleDiffuseSampler(smp: DiffuseSampler, in_dir: vec3<f32>) -> vec3<f32> {
    return normalize(smp.normal+normalize(rand_v4f32_gaussian().xyz));
}
fn applyDiffuseSampler(smp: DiffuseSampler, in_dir: vec3<f32>, out_dir: vec3<f32>) -> f32 {
    return max(dot(smp.normal,out_dir),0.0)*0.318309886; //1/pi * sin(theta)
}



struct VolumetricsReturn {
    dist: f32,
    emmission: f32,
    scattering: f32,
}

struct Ray {
    pos: vec3<f32>,
    dir: vec3<f32>,
}



struct TraceReturn {
    dist: f32,
    emm: f32,
    trsp: f32,
    smp: FullSampler,
}

fn combineTraceReturn(a: TraceReturn, b: TraceReturn) -> TraceReturn {
    if (a.dist<b.dist) {return a;} else {return b;}
}

const infinity = 1e38;

const NoIntersect = TraceReturn(infinity,0.0,0.0,UniformSampler);


#generic sdf by volumetric<sdf> as volumetric##
fn volumetric##(object: sdf, vray: Ray) -> TraceReturn {
    var p = rand_f32_expdist();
    var emm = 0.0;
    var dist = 0.0;
    for (var i = 0; i<sdf.steps; i++) {
        var vr = sdf.volumetric_eval(object,vray.pos+vray.dir*dist,vray.dir,i);
        let new_p = p - vr.dist*vr.scattering;
        if (new_p<0.0) {
            //p-d*l = 0
            //p = d*l
            //d = p/l
            vr.dist = p / vr.scattering;
        }
        else {p = new_p;}
        emm += vr.dist * vr.emmission;
        dist += vr.dist;
        if (new_p<0.0) {
            return TraceReturn(dist,emm,1.0,UniformSampler);
        }
    }
    return NoIntersect;
}
#endgen

fn coords_ray(coords: vec2<f32>) -> Ray {
    var coords_ = coords;
    coords_.x*=camera.aspect_ratio;
    coords_*=camera.fovtan;
    let pos_ = camera.inverse_view*vec4<f32>(0.0,0.0,0.0,1.0);
    let pos = pos_.xyz/pos_.w;
    let dir = -normalize((camera.inverse_view*vec4<f32>(coords_,1.0,0.0)).xyz);
	return Ray(pos,dir);
}

struct Quadratic1D {
    a: f32,
    b: f32,
    c: f32,
}

fn solve_Q1D(q: Quadratic1D) -> vec2<f32> {
    var dcm = q.b*q.b+(-4.0*q.a*q.c);
    if (dcm<0.0) {return vec2<f32>(infinity);}
    return (-q.b+vec2<f32>(1,-1)*sqrt(dcm))/(2.0*q.a);
}



fn qsolve(abc: vec3f) -> vec3f {
  let discr = abc.y*abc.y-4.0*abc.x*abc.z;
  if (discr < 0.0) {return vec3f(0,0,-1);}
  let sqd = sqrt(discr);
  return vec3f((-abc.y+vec2f(sqd,-sqd))/(2.0*abc.x),1.0);
}

struct QForm3d {
  pos: vec3f,
  zeropoint: f32,
  qform: mat3x3f, //qform must be transpose symmetric
}

fn basicAtmColor(pos: vec3f, wavelength: f32) -> vec2f {
    return vec2f(0.0,1.0);
}

fn basicAtmWavelengthCurve(wavelength: f32) -> f32 {
    let rwv = wavelength * 0.002;
    return rwv*rwv*rwv*rwv;
}

fn nullWavelengthCurve(wavelength: f32) -> f32 {
    return 1.0;
}

#generic color,trsp by Atmosphere<color,trsp> as Atmosphere##
struct Atmosphere## {
    qf: QForm3d,
}

struct AtmosphereObject## {
    qf: QForm3d,
    distratio: f32,
    wavelength: f32,
}



#define Atmosphere##.setWavelength setWavelengthAtm##
#define Atmosphere##.ObjectType AtmosphereObject##
fn setWavelengthAtm##(atm: Atmosphere##, wavelength: f32) -> AtmosphereObject## {
    return AtmosphereObject##(atm.qf,trsp(wavelength),wavelength);
}

#define AtmosphereObject##.trace trace_AtmosphereObject##
fn trace_AtmosphereObject##(atm: AtmosphereObject##, ray: Ray, maxDistance: f32) -> TraceReturn {
  let abc = ray_al_QF3d(ray,atm.qf);

  let a = abc.x;
  var b = abc.y;
  var c = abc.z;

  let c0 = c - 20.0;

  let discr = b*b-4.0*a*c0;

  if (discr<0.0) {return NoIntersect;}

  var q = (-b-sqrt(discr))/(2.0*a);

  if (q>0.0) {
    //a(x+q)²+b(x+q)+c
    //ax²+2axq+q²+bx+bq+cs
    //ax²+(2aq+b)x+q²+bq+c
    b = 2*a*q+b;
    c = 20.0;
  }
  else {
    q = 0.0;
  }


  let trsp = rand_f32();
  let tdist = -log(trsp)*atm.distratio;

  let gii = gaussintinv(a,b,c,tdist);
  if (!gii.exists) { return NoIntersect; }
  let clr = color(ray.pos+ray.dir*(gii.val+q),atm.wavelength);
  return TraceReturn(gii.val+q,clr.x,clr.y,UniformSampler);
}
#endgen


fn ray_al_QF3d(ray: Ray, qf: QForm3d) -> vec3f {
  // u = dot((rpos + t * ray.dir), atm.qform * (rpos + t * ray.dir));
  // u' = dot(ray.dir, atm.qform * (rpos + t * ray.dir)) + dot((rpos + t * ray.dir), atm.qform * ray.dir)
  // u'' = 2.0 * dot(ray.dir, atm.qform * ray.dir)


  let rpos = ray.pos-qf.pos;
  let qfrd = qf.qform * ray.dir;
  let qfrp = qf.qform * rpos;
  let a = dot(ray.dir, qfrd);
  let b = dot(ray.dir,qfrp) + dot(rpos,qfrd);
  let c = dot(rpos,qfrp) + qf.zeropoint;
  return vec3f(a,b,c);
}


fn moon_color(pos: vec3f, wavelength: f32) -> vec2f {
    let ng = psrdnoise3(normalize(pos),vec3f(0.0),0.0).gradient;
    return vec2f(0.0,0.5*sin(dot(ng,wavelength*vec3f(0.001,0.0015,0.002)))+0.5);
}

fn gg_color(pos: vec3f, wavelength: f32) -> vec2f {
    if (length(pos+vec3f(0.0,0.0,4.0))<0.01) {return vec2f(1.0,0.0);}


    let ng = psrdnoise3(pos,vec3f(0.0),0.0).gradient+psrdnoise3(pos*4.0,vec3f(0.0),0.0).gradient*0.25+psrdnoise3(pos*16.0,vec3f(0.0),0.0).gradient*0.0625;
    let vp = normalize(pos + cross(ng,pos)*0.01);
    var layer = vp.y*60.0;
    layer -= sin(layer);
    layer -= sin(layer);
    layer -= sin(layer);
    layer -= sin(layer);
    layer -= sin(layer);
    return vec2f(0,sin(sin(layer*0.3632)*wavelength*0.01)*0.5+0.5);
}


#generic color by SQFSolid<color> as SQFSolid##
struct SQFSolid## {
    qf: QForm3d,
    wavelength: f32
}

fn trace_SQFSolid##(solid: SQFSolid##, ray: Ray, maxDistance: f32) -> TraceReturn {
  let abc = ray_al_QF3d(ray,solid.qf);
  let solutions = qsolve(abc);
  if (solutions.z<0.0) {return NoIntersect;}
  if (solutions.y<0.0) {return NoIntersect;}
  let spos = solutions.y*ray.dir + ray.pos - solid.qf.pos;
  let snrm = normalize(spos * solid.qf.qform);
  if (dot(ray.dir,snrm)>0.0) {return NoIntersect;}
  let emtrsp: vec2f = color(spos,solid.wavelength);
  return TraceReturn(solutions.y,emtrsp.x,emtrsp.y,fromDiffuseSampler(DiffuseSampler(snrm)));
}
#define SQFSolid##.trace trace_SQFSolid##

#endgen

#generic color by QFSolid<color> as QFSolid##
struct QFSolid## {
    qf: QForm3d,
}

#define QFSolid##.setWavelength setWavelengthQFSolid##
#define QFSolid##.ObjectType SQFSolid<color>
fn setWavelengthQFSolid##(scene: QFSolid##, wavelength: f32) -> SQFSolid<color> {
    return SQFSolid<color>(scene.qf,wavelength);
}

#endgen

#generic nsteps by Atmosphere<nsteps> as Atmosphere##
struct Atmosphere## {
    pos: vec3<f32>,
    a: f32,
    c: f32,
}

fn AtmosphereAlongRay##(r: Ray, a: Atmosphere##) -> Quadratic1D {
    let offset = r.pos-a.pos;
    //a*dot(o+td,o+td)+c
    //a*(dot(o,o)+2t*dot(o,d)+t^2)+c
    //at^2+2at*dot(o,d)+at^2*dot(o,o)+c
    return Quadratic1D(a.a,2.0*a.a*dot(offset,r.dir),a.c+a.a*dot(offset,offset));
}


struct AtmosphereTracer## {
    atm: Atmosphere##,
    delta: f32,
    fractionalStepDither: f32,
}
#define AtmosphereTracer##.steps nsteps
#define AtmosphereTracer##.volumetric_eval volumetric_eval_VA##

fn volumetric_eval_VA##(va: AtmosphereTracer##, pos: vec3<f32>, dir: vec3<f32>, stepNumber: i32) -> VolumetricsReturn {
    let p = pos - va.atm.pos;
    let shift = va.atm.c + va.atm.a * dot(p,p);
    let progressDelta = (2.0*(f32(stepNumber)+va.fractionalStepDither)+1.0)/f32(nsteps);
    //sample along a squared path to increase samples early on
    return VolumetricsReturn(va.delta*progressDelta,0.0,exp(-shift));
}

fn traceAtmosphere##(va: Atmosphere##, r: Ray, maxDistance: f32) -> TraceReturn {
    var aq = AtmosphereAlongRay##(r,va);
    aq.c += 0.5*log(-(va.c+-8.0)*va.a);
    //shift zero point by log of derivative so that the algorithm is scaling-invariant
    aq.c -= 6.0;
    var s1 = solve_Q1D(aq).yx; //find small intersect
    s1.y = min(s1.y,maxDistance);
    aq.c += 12.0;
    let s2 = solve_Q1D(aq).yx; //find large intersect
    if (s1.x>=infinity) {return NoIntersect;} //clip intersections by spheres
    if (s2.x<infinity&&s2.x>0.0) {s1.y = min(s1.y,s2.x);}
    s1 = max(s1,vec2<f32>(0.0));
    if (s1.x==s1.y) {return NoIntersect;}
    let delta = (s1.y-s1.x)/f32(nsteps);
    let at = AtmosphereTracer##(va,delta,rand_f32());
    let extra_begin = at.delta*at.fractionalStepDither/f32(nsteps*nsteps);
    var tr = volumetric<AtmosphereTracer##>(at,Ray(r.pos+r.dir*(s1.x+extra_begin),r.dir));
    //open volumetric raytracing loop with volumetric data
    tr.dist+=s1.x;
    return tr;
}
#define Atmosphere##.trace traceAtmosphere##

#endgen

#generic nsteps by RayleighAtm<nsteps> as RayleighAtm##
struct RayleighAtm## {
    atm: Atmosphere<nsteps>,
}
#define RayleighAtm##.setWavelength setWavelengthRayleighAtm##
#define RayleighAtm##.ObjectType Atmosphere<nsteps>
fn setWavelengthRayleighAtm##(scene: RayleighAtm##, wavelength: f32) -> Atmosphere<nsteps> {
    let wavelength_log = log(wavelength)+-6.2146081;
    var atm = scene.atm;
    atm.c += wavelength_log*4.0;
    return atm;
}
#endgen

#generic ObjA,ObjB by ObjectUnion<ObjA,ObjB> as ObjectUnion##
struct ObjectUnion## {
    a: ObjA,
    b: ObjB,
}

fn traceObjectUnion##(obj: ObjectUnion##, r: Ray, maxDistance: f32) -> TraceReturn {
    let traa = ObjA.trace(obj.a,r,maxDistance);
    let trab = ObjB.trace(obj.b,r,min(traa.dist,maxDistance));
    return combineTraceReturn(traa,trab);
}
#define ObjectUnion##.trace traceObjectUnion##
#endgen

#generic SceneA,SceneB by SceneUnion<SceneA,SceneB> as SceneUnion##
struct SceneUnion## {
    a: SceneA,
    b: SceneB,
}
#define SceneUnion##.ObjectType ObjectUnion<SceneA.ObjectType,SceneB.ObjectType>
#define SceneUnion##.setWavelength setWavelengthSceneUnion##
fn setWavelengthSceneUnion##(scene: SceneUnion##, wavelength: f32) -> SceneUnion##.ObjectType {
    return SceneUnion##.ObjectType(SceneA.setWavelength(scene.a,wavelength),SceneB.setWavelength(scene.b,wavelength));
}
#endgen

#generic Scene by DistanceReducer<Scene> as DistanceReducer##
struct DistanceReducer## {
    scene: Scene,
    dplus: f32,
    center: vec3f,
}

struct DistanceReducerObj## {
    obj: Scene.ObjectType,
    dplus: f32,
    center: vec3f,
}

#define DistanceReducerObj##.trace traceDistanceReducerObj##
fn traceDistanceReducerObj##(obj: DistanceReducerObj##, r: Ray, maxDistance: f32) -> TraceReturn {
    let off = max(length(r.pos-obj.center)-obj.dplus,0.0);
    let r2 = Ray(r.pos+r.dir*off,r.dir);
    let tr = Scene.ObjectType.trace(obj.obj,r2,maxDistance);
    if (tr.dist>=infinity) {return NoIntersect;}
    return TraceReturn(tr.dist+off,tr.emm,tr.trsp,tr.smp);
}

#define DistanceReducer##.ObjectType DistanceReducerObj##
#define DistanceReducer##.setWavelength setWavelengthDistanceReducer##
fn setWavelengthDistanceReducer##(scene: DistanceReducer##, wavelength: f32) -> DistanceReducerObj## {
    return DistanceReducerObj##(Scene.setWavelength(scene.scene,wavelength),scene.dplus,scene.center);
}
#endgen

#generic Scene,iter by raytrace<Scene,iter> as raytrace##

fn raytrace##(scene: Scene, in_ray: Ray, sun_dir: vec3<f32>, sunVariance: f32, fardist: f32) -> vec3<f32> {
    var view = in_ray;
    let wavelength = rand_f32()*400.0+380.0;
    let iw = 1000.0 / wavelength;
    let power = iw*iw*iw*(1.0/(exp(iw)-1.0));
    let object: Scene.ObjectType = Scene.setWavelength(scene,wavelength);
    var clr: f32 = 0.0;
    var trsp: f32 = 1.0;
    for (var i = 0; i<iter; i++) {
        let intersect = Scene.ObjectType.trace(object,view,infinity);
        if (intersect.dist>fardist) {clr += 0.0001; break;}
        clr += intersect.emm*trsp;
        trsp *= intersect.trsp;
        let intersect_pos = view.pos+intersect.dist*view.dir;
        view.pos = intersect_pos;

        let csundir = sun_dir + rand_v4f32_gaussian().xyz*sunVariance;

        let sun_ray_change = applyFullSampler(intersect.smp,view.dir,csundir);

        view.dir = sampleFullSampler(intersect.smp,view.dir);

        let sun_ray = Ray(view.pos,csundir);
        let intersect_sun = Scene.ObjectType.trace(object,sun_ray,infinity);
        if (intersect_sun.dist>fardist) {clr += trsp*sun_ray_change*power;}
    }
    return wavelengthRGB(wavelength)*clr;
}
#endgen


fn fs_main_real(in: VertexOutput) -> vec4<f32> {
    let time = f32(camera.time_ms%6283)*0.001;

    init_rng_u32v2f32(camera.frame,in.frag_coord);
    var view_ray = coords_ray(in.frag_coord);

    let sun_dir = vec3<f32>(0.0,0.0,1.0);

    var out_color = vec4<f32>(0.0,0.0,0.0,0.0);

    let atm2pos = vec3<f32>(sin(time),0,cos(time))*10.0;

    let scene = DistanceReducer<SceneUnion<Atmosphere<basicAtmColor,basicAtmWavelengthCurve>,SceneUnion<Atmosphere<gg_color,nullWavelengthCurve>,QFSolid<moon_color>>>>(
        SceneUnion<Atmosphere<basicAtmColor,basicAtmWavelengthCurve>,SceneUnion<Atmosphere<gg_color,nullWavelengthCurve>,QFSolid<moon_color>>>(
            Atmosphere<basicAtmColor,basicAtmWavelengthCurve>(QForm3d(vec3<f32>(0.0),-259.0,mat3x3f(16.0,0.0,0.0,0.0,16.0,0.0,0.0,0.0,16.0))),
            SceneUnion<Atmosphere<gg_color,nullWavelengthCurve>,QFSolid<moon_color>>(
                Atmosphere<gg_color,nullWavelengthCurve>(QForm3d(vec3<f32>(0.0),-256.0*5.0,mat3x3f(16.0*5.0,0.0,0.0,0.0,16.0*5.0,0.0,0.0,0.0,16.0*5.0))),
                QFSolid<moon_color>(QForm3d(vec3<f32>(3,1,6),-0.01,mat3x3f(1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0))),
            ),
        ),10.0,vec3f(0),
    );

    for (var i = 0; i<16; i++) {
        out_color += vec4<f32>(raytrace<DistanceReducer<SceneUnion<Atmosphere<basicAtmColor,basicAtmWavelengthCurve>,SceneUnion<Atmosphere<gg_color,nullWavelengthCurve>,QFSolid<moon_color>>>>,3>(scene,view_ray,sun_dir,0.000894215938,100000000.0),1.0);
    }
    return vec4<f32>(pow(out_color.xyz/out_color.w,vec3<f32>(0.4545)), 1.0);
}

@fragment
fn fs_main(in: VertexOutput) -> @location(0) vec4<f32> {
    return fs_main_real(in);
}