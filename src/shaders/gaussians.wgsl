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
}