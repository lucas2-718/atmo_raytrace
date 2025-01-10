

//source: https://stackedboxes.org/2017/05/01/acklams-normal-quantile-function/
fn probit_half(p: f32) -> f32 {
    if p < 0.02425 {
        if (p<=0.0) {
            return -infinity;
        }
        let q = sqrt(-2*log(p));
        return (((((-7.784894002430293e-03*q+-3.223964580411365e-01)*q+-2.400758277161838e+00)*q+-2.549732539343734e+00)*q+4.374664141464968e+00)*q+2.938163982698783e+00) / ((((7.784695709041462e-03*q+3.224671290700398e-01)*q+2.445134137142996e+00)*q+3.754408661907416e+00)*q+1.0);
    }
    else {
        let q = p - 0.5;
        let r = q*q;
        return (((((-3.969683028665376e+01*r+2.209460984245205e+02)*r+-2.759285104469687e+02)*r+1.383577518672690e+02)*r+-3.066479806614716e+01)*r+2.506628277459239e+00)*q / (((((-5.447609879822406e+01*r+1.615858368580409e+02)*r+-1.556989798598866e+02)*r+6.680131188771972e+01)*r+-1.328068155288572e+01)*r+1.0);
    }
}

fn probit(p: f32) -> f32 {
    if p>0.5 {
        return -probit_half(1.0-p);
    }
    else {
        return probit_half(p);
    }
}


// from https://personal.math.ubc.ca/%7Ecbm/aands/page_299.htm
fn erfc_half(x: f32) -> f32 {
    let t = 1/(1+0.3275911*x);
    return t*(0.254829592+t*(-0.284496736+t*(1.421413741+t*(-1.453152027+1.061405429*t))))*exp(-x*x);
}

fn erfc(x: f32) -> f32 {
    if (x<0) {
        return 2.0-erfc_half(-x);
    }
    else {
        return erfc_half(x);
    }
}

fn normcdf(x: f32) -> f32 {
    return 0.5 * erfc(-0.707106781*x);
}




//workspace for neater functions: https://www.desmos.com/calculator/j5iecr5rmw

const HALF_SQRTPI = 0.886226925;
//gaussian integral
fn gint_0(x: f32) -> f32 {
    return HALF_SQRTPI*erfc(-x)-HALF_SQRTPI;
}

//quadratic gaussian integral
fn gint(x: f32, a: f32, b: f32, c: f32) -> f32 {
    let b2a = 0.5*b/a;
    let aisqrt = inverseSqrt(a);
    let asqrt = 1.0/aisqrt;
    return (gint_0((x+b2a)*asqrt)-gint_0(b2a*asqrt))*aisqrt*exp(0.5*b*b2a-c);
}

const INVSQRT2 = 0.707106781;
const INVSQRTPI = 0.564189584;
fn invgint_0(x: f32) -> f32 {
    return probit(x*INVSQRTPI+0.5)*INVSQRT2;
}


fn invgint(x: f32, a: f32, b: f32, c: f32) -> f32 {
    let b2a = 0.5*b/a;
    let aisqrt = inverseSqrt(a);
    let asqrt = 1.0/aisqrt;
    return invgint_0(x*exp(c+-0.5*b*b2a)*asqrt+gint_0(b2a*asqrt))*aisqrt-b2a;
}


fn invgint_approx(x: f32, b: f32, c: f32) -> f32 {
    let v = exp(-c)-x*b;
    if (v<=0.0) {return infinity;}
    return -(log(v)+c)/b;
}

fn invgint_approx_c2(x: f32, b: f32, c: f32, c2: f32) -> f32 {
    let v = exp(-c2)-x*b;
    if (v<=0.0) {return infinity;}
    return -(log(v)+c)/b;
}

fn invgint_approx_s(x: f32, a: f32, b: f32, c: f32, s: f32) -> f32 {
    let bpsa = b+s*a;
    return invgint_approx_c2(x,bpsa,c+s*bpsa,c)+s;
}

fn invgint_approx_2(x: f32, a: f32, b: f32, c: f32) -> f32 {
    let delta_0 = (-b+sign(b)*sqrt(abs(b*b+-4.0*a*c)))/2.0*a;
    return invgint_approx_s(x,a,b,c,invgint_approx_s(0.5*x,a,b,c,delta_0));
}

struct Atmosphere {
    pos: vec3<f32>,
    a: f32,
    c: f32,
}

struct Quadratic1D {
    a: f32,
    b: f32,
    c: f32,
}

struct ExpQuad { //quadratic in value
    q: Quadratic1D,
}

fn AtmosphereAlongRay(r: Ray, a: Atmosphere) -> ExpQuad {
    let offset = r.pos-a.pos;
    //a*dot(o+td,o+td)+c
    //a*(dot(o,o)+2t*dot(o,d)+t^2)+c
    //at^2+2at*dot(o,d)+at^2*dot(o,o)+c
    return ExpQuad(Quadratic1D(a.a,2.0*a.a*dot(offset,r.dir),a.c+a.a*dot(offset,offset)));
}

fn AtmosphereIntersect(a: Atmosphere, r: Ray, p: f32) -> f32 {
    return ExpQuadIntersect(AtmosphereAlongRay(r,a),p);
}

const LOGSQRTPI = 0.572364943;

fn ExpQuadIntersect(e: ExpQuad, p: f32) -> f32 { //p is in logarithmic transparency form

    let mh = ((e.q.b*e.q.b/(e.q.a*4.0))-e.q.c)+-0.5*log(e.q.a)+LOGSQRTPI;

    if (mh<-10.0) {
        return infinity;
    }


    if (mh>18) { // conditions for linear approximation
        return invgint_approx_2(p,e.q.a,e.q.b,e.q.c);
    }
    /*

    if (mh>3) {
        var blend = (mh+-3.0);
        let ivg = invgint(p,e.q.a,e.q.b,e.q.c);
        let ivga = invgint_approx_2(p,e.q.a,e.q.b,e.q.c);
        //if (ivg*2.0<ivga) {return ivga;}
        return mix(ivg,ivga,blend);
    }*/

    return invgint(p,e.q.a,e.q.b,e.q.c);
}