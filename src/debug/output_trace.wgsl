#define Atmosphere0.setWavelength setWavelengthAtm0
#define Atmosphere0.ObjectType AtmosphereObject0
#define AtmosphereObject0.trace trace_AtmosphereObject0
#define Atmosphere1.setWavelength setWavelengthAtm1
#define Atmosphere1.ObjectType AtmosphereObject1
#define AtmosphereObject1.trace trace_AtmosphereObject1
#define SQFSolid0.trace trace_SQFSolid0
#define QFSolid0.setWavelength setWavelengthQFSolid0
#define QFSolid0.ObjectType SQFSolid0
#define ObjectUnion0.trace traceObjectUnion0
#define SceneUnion0.ObjectType ObjectUnion0
#define SceneUnion0.setWavelength setWavelengthSceneUnion0
#define ObjectUnion1.trace traceObjectUnion1
#define SceneUnion1.ObjectType ObjectUnion1
#define SceneUnion1.setWavelength setWavelengthSceneUnion1
#define DistanceReducerObj0.trace traceDistanceReducerObj0
#define DistanceReducer0.ObjectType DistanceReducerObj0
#define DistanceReducer0.setWavelength setWavelengthDistanceReducer0


struct PolyApprox8 { // a polynomial approximation to a function of degree 7 with 8 terms
  v0: f32,
  v1: f32,
  v2: f32,
  v3: f32,
  v4: f32,
  v5: f32,
  v6: f32,
  v7: f32,
}

fn evalPA8(x: f32, PA8: PolyApprox8) -> f32 { //evaluate said polynomial approximation at a value of x
  return PA8.v0 + x * (PA8.v1 + x * (PA8.v2 + x * (PA8.v3 + x * (PA8.v4 + x * (PA8.v5 + x * (PA8.v6 + x * PA8.v7))))));
}

//https://www.desmos.com/calculator/tna81tgvxv

const APLwe = PolyApprox8(
  -0.120782237635,-0.564189583548,0.181690113816/2.0,-0.0770794524765/6.0,
  0.0286926705134/24.0,0.000784479900784/120.0,-0.0190823167305/720.0,0.0232360953352/5040.0,
);

const APLu = PolyApprox8(
  0.987035292796,-0.0124843581586,-0.0115803507317/2.0,-0.00992894435104/6.0,
  -0.00704736805704/24.0,-0.00237686655914/120.0,0.00426971523001/720.0,0.0113907190903/5040.0,
);

const APLi = PolyApprox8(
  0.773183686502,-0.132461794957,-0.0394860061426/2.0,0.0212877625587/6.0,
  0.0238912196287/24.0,-0.017385258654/120.0,-0.0309744296964/720.0,0.0360867052988/5040.0,
);

fn partial_gsi(x: f32) -> f32 { //gaussian integral with only the a parameter variable
  if (x<0.00127) {return 1.0-2.0*x;}
  let lnx = log(x);
  var PA8 = APLu;
  var RX = lnx+5;
  if (x>0.04941) {
    if (x<0.59737) {
      PA8 = APLi;
      RX = lnx+1.5;
    }
    else {
      PA8 = APLwe;
      RX = inverseSqrt(x);
    }
  }
  let ov = evalPA8(RX,PA8);
  if (x>=0.59737) {return exp(ov)*RX;}
  else {return ov;}
}

fn gaussint(a: f32, b: f32, c: f32) -> f32 { //gaussian integral from 0 to infinity with parameters a,b,c
  let invb = 1.0/b;
  var offset = 0.0;
  if (b<0.0) {
    offset = exp(b*b*0.25/a-c)*inverseSqrt(a)*1.77245385091;
  }
  return partial_gsi(a*invb*invb)*exp(-c)*invb+offset;
}

//https://www.desmos.com/calculator/ml9ve57fvh

const IGAPL1 = PolyApprox8(-1.1048425129669768,-0.2683590158037767,-0.02543119659211774,0.0035554855168832074,-0.0004854402421475229,0.000044214401616525186,0.000002282015164832541,-9.798678623353175e-7);
const IGAPL2 = PolyApprox8(-1.5063549781243872,-1.3982330953801176,-0.27122475027692694,-0.047633939453939345,-0.006336870859034412,-0.0006166520112380169,-0.00004519393286024354,-0.000003494632365975991);

fn invprobitexp_(x: f32) -> f32 { //inverse probit of 0.5*e^-x over the domain x>0.0
  let lgx = log(x);
  var RX = lgx-3.0;
  if (x>226.24972) {
    RX = lgx - 7.0;
    let J6U = -2.186356831949054 + RX * (-0.18307284193908296 + RX * (0.008716879077226663 + RX * -0.0009840919021816656));
    return exp(exp(J6U)-1.0+log(lgx)-0.5*lgx) - sqrt(2.0*x);
  }
  var PA8 = IGAPL1;
  if (x<7.25318) {
    PA8 = IGAPL2;
    RX = log(x+0.69314718056)-1.0;
  }
  let O = evalPA8(RX,PA8);
  if (x>=7.25318) {
    return exp(O) - sqrt(2.0*x);
  }
  else {
    return O;
  }
}

fn invprobitexp(x: f32) -> f32 { //inverse probit of 0.5*e^-x
  var X = x;
  if (x<0.0) {X = -log(2.0-exp(-x));}
  return invprobitexp_(X)*sign(x);
}

//https://www.desmos.com/calculator/fjoqqeukhg

fn fullgaussint(a: f32, b_: f32, c: f32, x_: f32) -> f32 { //gaussian integral with all quadratic parameters
  var b = b_;
  var x = x_;
  if (b<0) {
    b = -b;
    x = -x;
  }
  let gi = gaussint(a,b,c)-gaussint(a,b+2.0*a*x,c+b*x+a*x*x);
  if (b<0) {return -gi;}
  else {return gi;}
}

struct GIIRet { //optional f32 type
  val: f32,
  exists: bool,
}

fn gaussintinv_b_only(b: f32, u: f32) -> GIIRet { //inverse gaussian integral with only a variable b parameter

  let diff = gaussint(1.0,abs(b),0.0)-u*sign(b);

  if (diff<0.0) { return GIIRet(0.0,false); }


  let farg = b*b*0.25-log(diff)-0.120782237635;

  if (farg < -0.69314718056) { return GIIRet(0.0,false);}

  let fv = 0.707106781187*invprobitexp(farg);
  return GIIRet(-0.5*b-sign(b)*fv,true);
}

fn gaussintinv(a: f32, b: f32, c: f32, u: f32) -> GIIRet { //inverse gaussian integral with all necessary parameters
  let isqrta = inverseSqrt(a);

  let gii = gaussintinv_b_only(b*isqrta,exp(c)*u/isqrta);
  if (!gii.exists) {return gii;}
  return GIIRet(isqrta*gii.val,true);
}// psrdnoise3.wgsl

//
// Authors: Stefan Gustavson (stefan.gustavson@gmail.com)
// and Ian McEwan (ijm567@gmail.com)
// Version 2022-02-28, published under the MIT license (see below)
//
// Copyright (c) 2021-2022 Stefan Gustavson and Ian McEwan.
//
// Permission is hereby granted, free of charge, to any person obtaining a
// copy of this software and associated documentation files (the "Software"),
// to deal in the Software without restriction, including without limitation
// the rights to use, copy, modify, merge, publish, distribute, sublicense,
// and/or sell copies of the Software, and to permit persons to whom the
// Software is furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included
// in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
// THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
// FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
// DEALINGS IN THE SOFTWARE.
//

// WGSL lacks overloading of user defined functions, and considering
// the unfinished state of the platform I don't trust the dead code
// removal, so the functions are named after their argument lists:
//
//	psrnoise3(x: vec3<f32>, p: vec3<f32>, alpha: f32) -> f32
//	psnoise3(x: vec3<f32>, p: vec3<f32>) -> f32
//	srnoise3(x: vec3<f32>, alpha: f32) -> f32
//	snoise3(x: vec3<f32>) -> f32
//	psrdnoise3(x: vec3<f32>, p: vec3<f32>, alpha: f32) -> NG3
//	psdnoise3(x: vec3<f32>, p: vec3<f32>) -> NG3
//	srdnoise3(x: vec3<f32>, alpha: f32) -> NG3
//	sdnoise3(x: vec3<f32>) -> NG3
// The struct type NG3 is declared below.

// Struct for returning noise and its analytic gradient
struct NG3 {
	noise: f32,
	gradient: vec3<f32>,
};

fn mod289v4f(i: vec4<f32>) -> vec4<f32> {
	return i - floor(i / 289.0) * 289.0;
}

fn permute289v4f(i: vec4<f32>) -> vec4<f32>
{
	var im: vec4<f32> = mod289v4f(i);
	return mod289v4f((im*34.0 + 10.0)*im);
}

fn psrnoise3(x: vec3<f32>, p: vec3<f32>, alpha: f32) -> f32
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var vx: vec4<f32>;
	var vy: vec4<f32>;
	var vz: vec4<f32>;

	if(any(p > vec3<f32>(0.0))) {
		vx = vec4<f32>(v0.x, v1.x, v2.x, v3.x);
		vy = vec4<f32>(v0.y, v1.y, v2.y, v3.y);
		vz = vec4<f32>(v0.z, v1.z, v2.z, v3.z);
		if(p.x > 0.0) {
			vx = vx - floor(vx / p.x) * p.x;
		}
		if(p.y > 0.0) {
			vy = vy - floor(vy / p.y) * p.y;
		}
		if(p.z > 0.0) {
			vz = vz - floor(vz / p.z) * p.z;
		}
		i0 = floor(M * vec3<f32>(vx.x, vy.x, vz.x) + 0.5);
		i1 = floor(M * vec3<f32>(vx.y, vy.y, vz.y) + 0.5);
		i2 = floor(M * vec3<f32>(vx.z, vy.z, vz.z) + 0.5);
		i3 = floor(M * vec3<f32>(vx.w, vy.w, vz.w) + 0.5);
	}

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;
	var px: vec4<f32>;
	var py: vec4<f32>;
	var pz: vec4<f32>;
	var Sp: vec4<f32>;
	var Cp: vec4<f32>;
	var Ctp: vec4<f32>;
	var qx: vec4<f32>;
	var qy: vec4<f32>;
	var qz: vec4<f32>;
	var Sa: vec4<f32>;
	var Ca: vec4<f32>;

	if(alpha != 0.0)
	{
		px = Ct * sz_;
		py = St * sz_;
		pz = sz;
		Sp = sin(psi);
		Cp = cos(psi);
		Ctp = St*Sp - Ct*Cp;
		qx = mix( Ctp*St, Sp, sz);
		qy = mix(-Ctp*Ct, Cp, sz);
		qz = -(py*Cp + px*Sp);
		Sa = vec4<f32>(sin(alpha));
		Ca = vec4<f32>(cos(alpha));
		gx = Ca*px + Sa*qx;
		gy = Ca*py + Sa*qy;
		gz = Ca*pz + Sa*qz;
	}
	else
	{
		gx = Ct * sz_;
		gy = St * sz_;
		gz = sz;
	}

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = dot(w3, gdotx);

	return 39.5 * n;
}

fn psnoise3(x: vec3<f32>, p: vec3<f32>) -> f32
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var vx: vec4<f32>;
	var vy: vec4<f32>;
	var vz: vec4<f32>;

	if(any(p > vec3<f32>(0.0))) {
		vx = vec4<f32>(v0.x, v1.x, v2.x, v3.x);
		vy = vec4<f32>(v0.y, v1.y, v2.y, v3.y);
		vz = vec4<f32>(v0.z, v1.z, v2.z, v3.z);
		if(p.x > 0.0) {
			vx = vx - floor(vx / p.x) * p.x;
		}
		if(p.y > 0.0) {
			vy = vy - floor(vy / p.y) * p.y;
		}
		if(p.z > 0.0) {
			vz = vz - floor(vz / p.z) * p.z;
		}
		i0 = floor(M * vec3<f32>(vx.x, vy.x, vz.x) + 0.5);
		i1 = floor(M * vec3<f32>(vx.y, vy.y, vz.y) + 0.5);
		i2 = floor(M * vec3<f32>(vx.z, vy.z, vz.z) + 0.5);
		i3 = floor(M * vec3<f32>(vx.w, vy.w, vz.w) + 0.5);
	}

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;

	gx = Ct * sz_;
	gy = St * sz_;
	gz = sz;

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = dot(w3, gdotx);

	return 39.5 * n;
}

fn srnoise3(x: vec3<f32>, alpha: f32) -> f32
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;
	var px: vec4<f32>;
	var py: vec4<f32>;
	var pz: vec4<f32>;
	var Sp: vec4<f32>;
	var Cp: vec4<f32>;
	var Ctp: vec4<f32>;
	var qx: vec4<f32>;
	var qy: vec4<f32>;
	var qz: vec4<f32>;
	var Sa: vec4<f32>;
	var Ca: vec4<f32>;

	if(alpha != 0.0)
	{
		px = Ct * sz_;
		py = St * sz_;
		pz = sz;
		Sp = sin(psi);
		Cp = cos(psi);
		Ctp = St*Sp - Ct*Cp;
		qx = mix( Ctp*St, Sp, sz);
		qy = mix(-Ctp*Ct, Cp, sz);
		qz = -(py*Cp + px*Sp);
		Sa = vec4<f32>(sin(alpha));
		Ca = vec4<f32>(cos(alpha));
		gx = Ca*px + Sa*qx;
		gy = Ca*py + Sa*qy;
		gz = Ca*pz + Sa*qz;
	}
	else
	{
		gx = Ct * sz_;
		gy = St * sz_;
		gz = sz;
	}

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = dot(w3, gdotx);

	return 39.5 * n;
}

fn snoise3(x: vec3<f32>) -> f32
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;

	gx = Ct * sz_;
	gy = St * sz_;
	gz = sz;

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = dot(w3, gdotx);

	return 39.5 * n;
}

// Versions computing their gradient and returning a struct

fn psrdnoise3(x: vec3<f32>, p: vec3<f32>, alpha: f32) -> NG3
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var vx: vec4<f32>;
	var vy: vec4<f32>;
	var vz: vec4<f32>;

	if(any(p > vec3<f32>(0.0))) {
		vx = vec4<f32>(v0.x, v1.x, v2.x, v3.x);
		vy = vec4<f32>(v0.y, v1.y, v2.y, v3.y);
		vz = vec4<f32>(v0.z, v1.z, v2.z, v3.z);
		if(p.x > 0.0) {
			vx = vx - floor(vx / p.x) * p.x;
		}
		if(p.y > 0.0) {
			vy = vy - floor(vy / p.y) * p.y;
		}
		if(p.z > 0.0) {
			vz = vz - floor(vz / p.z) * p.z;
		}
		i0 = floor(M * vec3<f32>(vx.x, vy.x, vz.x) + 0.5);
		i1 = floor(M * vec3<f32>(vx.y, vy.y, vz.y) + 0.5);
		i2 = floor(M * vec3<f32>(vx.z, vy.z, vz.z) + 0.5);
		i3 = floor(M * vec3<f32>(vx.w, vy.w, vz.w) + 0.5);
	}

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;
	var px: vec4<f32>;
	var py: vec4<f32>;
	var pz: vec4<f32>;
	var Sp: vec4<f32>;
	var Cp: vec4<f32>;
	var Ctp: vec4<f32>;
	var qx: vec4<f32>;
	var qy: vec4<f32>;
	var qz: vec4<f32>;
	var Sa: vec4<f32>;
	var Ca: vec4<f32>;

	if(alpha != 0.0)
	{
		px = Ct * sz_;
		py = St * sz_;
		pz = sz;
		Sp = sin(psi);
		Cp = cos(psi);
		Ctp = St*Sp - Ct*Cp;
		qx = mix( Ctp*St, Sp, sz);
		qy = mix(-Ctp*Ct, Cp, sz);
		qz = -(py*Cp + px*Sp);
		Sa = vec4<f32>(sin(alpha));
		Ca = vec4<f32>(cos(alpha));
		gx = Ca*px + Sa*qx;
		gy = Ca*py + Sa*qy;
		gz = Ca*pz + Sa*qz;
	}
	else
	{
		gx = Ct * sz_;
		gy = St * sz_;
		gz = sz;
	}

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = 39.5 * dot(w3, gdotx);

	var dw: vec4<f32> = -6.0 * w2 * gdotx;
	var dn0: vec3<f32> = w3.x * g0 + dw.x * x0;
	var dn1: vec3<f32> = w3.y * g1 + dw.y * x1;
	var dn2: vec3<f32> = w3.z * g2 + dw.z * x2;
	var dn3: vec3<f32> = w3.w * g3 + dw.w * x3;
	var g: vec3<f32> = 39.5 * (dn0 + dn1 + dn2 + dn3);

	return NG3(n, g);
}

fn psdnoise3(x: vec3<f32>, p: vec3<f32>) -> NG3
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var vx: vec4<f32>;
	var vy: vec4<f32>;
	var vz: vec4<f32>;

	if(any(p > vec3<f32>(0.0))) {
		vx = vec4<f32>(v0.x, v1.x, v2.x, v3.x);
		vy = vec4<f32>(v0.y, v1.y, v2.y, v3.y);
		vz = vec4<f32>(v0.z, v1.z, v2.z, v3.z);
		if(p.x > 0.0) {
			vx = vx - floor(vx / p.x) * p.x;
		}
		if(p.y > 0.0) {
			vy = vy - floor(vy / p.y) * p.y;
		}
		if(p.z > 0.0) {
			vz = vz - floor(vz / p.z) * p.z;
		}
		i0 = floor(M * vec3<f32>(vx.x, vy.x, vz.x) + 0.5);
		i1 = floor(M * vec3<f32>(vx.y, vy.y, vz.y) + 0.5);
		i2 = floor(M * vec3<f32>(vx.z, vy.z, vz.z) + 0.5);
		i3 = floor(M * vec3<f32>(vx.w, vy.w, vz.w) + 0.5);
	}

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;

	gx = Ct * sz_;
	gy = St * sz_;
	gz = sz;

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = 39.5 * dot(w3, gdotx);

	var dw: vec4<f32> = -6.0 * w2 * gdotx;
	var dn0: vec3<f32> = w3.x * g0 + dw.x * x0;
	var dn1: vec3<f32> = w3.y * g1 + dw.y * x1;
	var dn2: vec3<f32> = w3.z * g2 + dw.z * x2;
	var dn3: vec3<f32> = w3.w * g3 + dw.w * x3;
	var g: vec3<f32> = 39.5 * (dn0 + dn1 + dn2 + dn3);

	return NG3(n, g);
}

fn srdnoise3(x: vec3<f32>, alpha: f32) -> NG3
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;
	var px: vec4<f32>;
	var py: vec4<f32>;
	var pz: vec4<f32>;
	var Sp: vec4<f32>;
	var Cp: vec4<f32>;
	var Ctp: vec4<f32>;
	var qx: vec4<f32>;
	var qy: vec4<f32>;
	var qz: vec4<f32>;
	var Sa: vec4<f32>;
	var Ca: vec4<f32>;

	if(alpha != 0.0)
	{
		px = Ct * sz_;
		py = St * sz_;
		pz = sz;
		Sp = sin(psi);
		Cp = cos(psi);
		Ctp = St*Sp - Ct*Cp;
		qx = mix( Ctp*St, Sp, sz);
		qy = mix(-Ctp*Ct, Cp, sz);
		qz = -(py*Cp + px*Sp);
		Sa = vec4<f32>(sin(alpha));
		Ca = vec4<f32>(cos(alpha));
		gx = Ca*px + Sa*qx;
		gy = Ca*py + Sa*qy;
		gz = Ca*pz + Sa*qz;
	}
	else
	{
		gx = Ct * sz_;
		gy = St * sz_;
		gz = sz;
	}

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = 39.5 * dot(w3, gdotx);

	var dw: vec4<f32> = -6.0 * w2 * gdotx;
	var dn0: vec3<f32> = w3.x * g0 + dw.x * x0;
	var dn1: vec3<f32> = w3.y * g1 + dw.y * x1;
	var dn2: vec3<f32> = w3.z * g2 + dw.z * x2;
	var dn3: vec3<f32> = w3.w * g3 + dw.w * x3;
	var g: vec3<f32> = 39.5 * (dn0 + dn1 + dn2 + dn3);

	return NG3(n, g);
}

fn sdnoise3(x: vec3<f32>) -> NG3
{
	let M = mat3x3<f32>(0.0, 1.0, 1.0, 1.0, 0.0, 1.0,  1.0, 1.0, 0.0);
	let Mi = mat3x3<f32>(-0.5, 0.5, 0.5, 0.5,-0.5, 0.5, 0.5, 0.5,-0.5);

	var uvw: vec3<f32>;
	var i0: vec3<f32>;
	var i1: vec3<f32>;
	var i2: vec3<f32>;
	var i3: vec3<f32>;
	var f0: vec3<f32>;
	var gt_: vec3<f32>;
	var lt_: vec3<f32>;
	var gt: vec3<f32>;
	var lt: vec3<f32>;
	var o1: vec3<f32>;
	var o2: vec3<f32>;
	var v0: vec3<f32>;
	var v1: vec3<f32>;
	var v2: vec3<f32>;
	var v3: vec3<f32>;
	var x0: vec3<f32>;
	var x1: vec3<f32>;
	var x2: vec3<f32>;
	var x3: vec3<f32>;

	uvw = M * x;
	i0 = floor(uvw);
	f0 = uvw - i0;
	gt_ = step(f0.xyx, f0.yzz);
	lt_ = 1.0 - gt_;
	gt = vec3<f32>(lt_.z, gt_.xy);
	lt = vec3<f32>(lt_.xy, gt_.z);
	o1 = min( gt, lt );
	o2 = max( gt, lt );
	i1 = i0 + o1;
	i2 = i0 + o2;
	i3 = i0 + vec3<f32>(1.0,1.0,1.0);
	v0 = Mi * i0;
	v1 = Mi * i1;
	v2 = Mi * i2;
	v3 = Mi * i3;
	x0 = x - v0;
	x1 = x - v1;
	x2 = x - v2;
	x3 = x - v3;

	var hash: vec4<f32>;
	var theta: vec4<f32>;
	var sz: vec4<f32>;
	var psi: vec4<f32>;
	var St: vec4<f32>;
	var Ct: vec4<f32>;
	var sz_: vec4<f32>;

	hash = permute289v4f( permute289v4f( permute289v4f(
		vec4<f32>(i0.z, i1.z, i2.z, i3.z ))
		+ vec4<f32>(i0.y, i1.y, i2.y, i3.y ))
		+ vec4<f32>(i0.x, i1.x, i2.x, i3.x ));
	theta = hash * 3.883222077;
	sz = hash * -0.006920415 + 0.996539792;
	psi = hash * 0.108705628;
	Ct = cos(theta);
	St = sin(theta);
	sz_ = sqrt( 1.0 - sz*sz );

	var gx: vec4<f32>;
	var gy: vec4<f32>;
	var gz: vec4<f32>;

	gx = Ct * sz_;
	gy = St * sz_;
	gz = sz;

	var g0: vec3<f32>;
	var g1: vec3<f32>;
	var g2: vec3<f32>;
	var g3: vec3<f32>;
	var w: vec4<f32>;
	var w2: vec4<f32>;
	var w3: vec4<f32>;
	var gdotx: vec4<f32>;
	var n: f32;

	g0 = vec3<f32>(gx.x, gy.x, gz.x);
	g1 = vec3<f32>(gx.y, gy.y, gz.y);
	g2 = vec3<f32>(gx.z, gy.z, gz.z);
	g3 = vec3<f32>(gx.w, gy.w, gz.w);
	w = 0.5 - vec4<f32>(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3));
	w = max(w, vec4<f32>(0.0, 0.0, 0.0, 0.0));
	w2 = w * w;
	w3 = w2 * w;
	gdotx = vec4<f32>(dot(g0,x0), dot(g1,x1), dot(g2,x2), dot(g3,x3));
	n = 39.5 * dot(w3, gdotx);

	var dw: vec4<f32> = -6.0 * w2 * gdotx;
	var dn0: vec3<f32> = w3.x * g0 + dw.x * x0;
	var dn1: vec3<f32> = w3.y * g1 + dw.y * x1;
	var dn2: vec3<f32> = w3.z * g2 + dw.z * x2;
	var dn3: vec3<f32> = w3.w * g3 + dw.w * x3;
	var g: vec3<f32> = 39.5 * (dn0 + dn1 + dn2 + dn3);

	return NG3(n, g);
}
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



















struct Atmosphere0 {
    qf: QForm3d,
}

struct AtmosphereObject0 {
    qf: QForm3d,
    distratio: f32,
    wavelength: f32,
}



fn setWavelengthAtm0(atm: Atmosphere0, wavelength: f32) -> AtmosphereObject0 {
    return AtmosphereObject0(atm.qf,basicAtmWavelengthCurve(wavelength),wavelength);
}

fn trace_AtmosphereObject0(atm: AtmosphereObject0, ray: Ray, maxDistance: f32) -> TraceReturn {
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


  let basicAtmWavelengthCurve = rand_f32();
  let tdist = -log(basicAtmWavelengthCurve)*atm.distratio;

  let gii = gaussintinv(a,b,c,tdist);
  if (!gii.exists) { return NoIntersect; }
  let clr = basicAtmColor(ray.pos+ray.dir*(gii.val+q),atm.wavelength);
  return TraceReturn(gii.val+q,clr.x,clr.y,UniformSampler);
}
struct Atmosphere1 {
    qf: QForm3d,
}

struct AtmosphereObject1 {
    qf: QForm3d,
    distratio: f32,
    wavelength: f32,
}



fn setWavelengthAtm1(atm: Atmosphere1, wavelength: f32) -> AtmosphereObject1 {
    return AtmosphereObject1(atm.qf,nullWavelengthCurve(wavelength),wavelength);
}

fn trace_AtmosphereObject1(atm: AtmosphereObject1, ray: Ray, maxDistance: f32) -> TraceReturn {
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


  let nullWavelengthCurve = rand_f32();
  let tdist = -log(nullWavelengthCurve)*atm.distratio;

  let gii = gaussintinv(a,b,c,tdist);
  if (!gii.exists) { return NoIntersect; }
  let clr = gg_color(ray.pos+ray.dir*(gii.val+q),atm.wavelength);
  return TraceReturn(gii.val+q,clr.x,clr.y,UniformSampler);
}
struct SQFSolid0 {
    qf: QForm3d,
    wavelength: f32
}

fn trace_SQFSolid0(solid: SQFSolid0, ray: Ray, maxDistance: f32) -> TraceReturn {
  let abc = ray_al_QF3d(ray,solid.qf);
  let solutions = qsolve(abc);
  if (solutions.z<0.0) {return NoIntersect;}
  if (solutions.y<0.0) {return NoIntersect;}
  let spos = solutions.y*ray.dir + ray.pos - solid.qf.pos;
  let snrm = normalize(spos * solid.qf.qform);
  if (dot(ray.dir,snrm)>0.0) {return NoIntersect;}
  let emtrsp: vec2f = moon_color(spos,solid.wavelength);
  return TraceReturn(solutions.y,emtrsp.x,emtrsp.y,fromDiffuseSampler(DiffuseSampler(snrm)));
}

struct QFSolid0 {
    qf: QForm3d,
}

fn setWavelengthQFSolid0(scene: QFSolid0, wavelength: f32) -> SQFSolid0 {
    return SQFSolid0(scene.qf,wavelength);
}

struct ObjectUnion0 {
    a: Atmosphere0.ObjectType,
    b: SceneUnion1.ObjectType,
}

fn traceObjectUnion0(obj: ObjectUnion0, r: Ray, maxDistance: f32) -> TraceReturn {
    let traa = Atmosphere0.ObjectType.trace(obj.a,r,maxDistance);
    let trab = SceneUnion1.ObjectType.trace(obj.b,r,min(traa.dist,maxDistance));
    return combineTraceReturn(traa,trab);
}
struct SceneUnion0 {
    a: Atmosphere0,
    b: SceneUnion1,
}
fn setWavelengthSceneUnion0(scene: SceneUnion0, wavelength: f32) -> SceneUnion0.ObjectType {
    return SceneUnion0.ObjectType(Atmosphere0.setWavelength(scene.a,wavelength),SceneUnion1.setWavelength(scene.b,wavelength));
}
struct ObjectUnion1 {
    a: Atmosphere1.ObjectType,
    b: QFSolid0.ObjectType,
}

fn traceObjectUnion1(obj: ObjectUnion1, r: Ray, maxDistance: f32) -> TraceReturn {
    let traa = Atmosphere1.ObjectType.trace(obj.a,r,maxDistance);
    let trab = QFSolid0.ObjectType.trace(obj.b,r,min(traa.dist,maxDistance));
    return combineTraceReturn(traa,trab);
}
struct SceneUnion1 {
    a: Atmosphere1,
    b: QFSolid0,
}
fn setWavelengthSceneUnion1(scene: SceneUnion1, wavelength: f32) -> SceneUnion1.ObjectType {
    return SceneUnion1.ObjectType(Atmosphere1.setWavelength(scene.a,wavelength),QFSolid0.setWavelength(scene.b,wavelength));
}
struct DistanceReducer0 {
    scene: SceneUnion0,
    dplus: f32,
    center: vec3f,
}

struct DistanceReducerObj0 {
    obj: SceneUnion0.ObjectType,
    dplus: f32,
    center: vec3f,
}

fn traceDistanceReducerObj0(obj: DistanceReducerObj0, r: Ray, maxDistance: f32) -> TraceReturn {
    let off = max(length(r.pos-obj.center)-obj.dplus,0.0);
    let r2 = Ray(r.pos+r.dir*off,r.dir);
    let tr = SceneUnion0.ObjectType.trace(obj.obj,r2,maxDistance);
    if (tr.dist>=infinity) {return NoIntersect;}
    return TraceReturn(tr.dist+off,tr.emm,tr.trsp,tr.smp);
}

fn setWavelengthDistanceReducer0(scene: DistanceReducer0, wavelength: f32) -> DistanceReducerObj0 {
    return DistanceReducerObj0(SceneUnion0.setWavelength(scene.scene,wavelength),scene.dplus,scene.center);
}

fn raytrace0(scene: DistanceReducer0, in_ray: Ray, sun_dir: vec3<f32>, sunVariance: f32, fardist: f32) -> vec3<f32> {
    var view = in_ray;
    let wavelength = rand_f32()*400.0+380.0;
    let iw = 1000.0 / wavelength;
    let power = iw*iw*iw*(1.0/(exp(iw)-1.0));
    let object: DistanceReducer0.ObjectType = DistanceReducer0.setWavelength(scene,wavelength);
    var clr: f32 = 0.0;
    var trsp: f32 = 1.0;
    for (var i = 0; i<3; i++) {
        let intersect = DistanceReducer0.ObjectType.trace(object,view,infinity);
        if (intersect.dist>fardist) {clr += 0.0001; break;}
        clr += intersect.emm*trsp;
        trsp *= intersect.trsp;
        let intersect_pos = view.pos+intersect.dist*view.dir;
        view.pos = intersect_pos;

        let csundir = sun_dir + rand_v4f32_gaussian().xyz*sunVariance;

        let sun_ray_change = applyFullSampler(intersect.smp,view.dir,csundir);

        view.dir = sampleFullSampler(intersect.smp,view.dir);

        let sun_ray = Ray(view.pos,csundir);
        let intersect_sun = DistanceReducer0.ObjectType.trace(object,sun_ray,infinity);
        if (intersect_sun.dist>fardist) {clr += trsp*sun_ray_change*power;}
    }
    return wavelengthRGB(wavelength)*clr;
}
fn fs_main_real(in: VertexOutput) -> vec4<f32> {
    let time = f32(camera.time_ms%6283)*0.001;

    init_rng_u32v2f32(camera.frame,in.frag_coord);
    var view_ray = coords_ray(in.frag_coord);

    let sun_dir = vec3<f32>(0.0,0.0,1.0);

    var out_color = vec4<f32>(0.0,0.0,0.0,0.0);

    let atm2pos = vec3<f32>(sin(time),0,cos(time))*10.0;

    let scene = DistanceReducer0(
        SceneUnion0(
            Atmosphere0(QForm3d(vec3<f32>(0.0),-259.0,mat3x3f(16.0,0.0,0.0,0.0,16.0,0.0,0.0,0.0,16.0))),
            SceneUnion1(
                Atmosphere1(QForm3d(vec3<f32>(0.0),-256.0*5.0,mat3x3f(16.0*5.0,0.0,0.0,0.0,16.0*5.0,0.0,0.0,0.0,16.0*5.0))),
                QFSolid0(QForm3d(vec3<f32>(3,1,6),-0.01,mat3x3f(1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0))),
            ),
        ),10.0,vec3f(0),
    );

    for (var i = 0; i<16; i++) {
        out_color += vec4<f32>(raytrace0(scene,view_ray,sun_dir,0.000894215938,100000000.0),1.0);
    }
    return vec4<f32>(pow(out_color.xyz/out_color.w,vec3<f32>(0.4545)), 1.0);
}

@fragment
fn fs_main(in: VertexOutput) -> @location(0) vec4<f32> {
    return fs_main_real(in);
}