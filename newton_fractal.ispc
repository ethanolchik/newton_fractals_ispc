// Compact complex type: (real, imaginary)
struct Complex {
    float re;
    float im;
};

// Cheap constructor
inline Complex C(float re, float im) {
    Complex z; z.re = re; z.im = im;
    return z;
}

// |z|^2
inline float abs2(Complex z) {
    return z.re * z.re + z.im * z.im;
}

// |a - b|^2
inline float dist2(Complex a, Complex b) {
    float dr = a.re - b.re;
    float di = a.im - b.im;
    return dr * dr + di * di;
}

// a * b  (complex multiply)
inline Complex mulc(Complex a, Complex b) {
    return C(a.re * b.re - a.im * b.im,
             a.re * b.im + a.im * b.re);
}

// a * s  (scalar multiply)
inline Complex mulc_scalar(Complex a, float s) {
    return C(a.re * s, a.im * s);
}

// a / b  (complex divide) — guarded denom
inline Complex divc(Complex a, Complex b) {
    float denom = b.re * b.re + b.im * b.im + 1e-20f;
    return C((a.re * b.re + a.im * b.im) / denom,
             (a.im * b.re - a.re * b.im) / denom);
}

// z^e by exponentiation-by-squaring
inline Complex powc(Complex base, uniform int e) {
    Complex result = C(1.0f, 0.0f);
    Complex p = base;
    uniform int n = e;
    while (n > 0) {
        if ((n & 1) != 0) result = mulc(result, p);
        p = mulc(p, p);
        n >>= 1;
    }
    return result;
}

// f'(z) = n * z^(n-1)
inline Complex derivative(Complex z, uniform int n) {
    return mulc_scalar(powc(z, n - 1), (uniform float)n);
}

export void newton_ispc(uniform int width,
                        uniform int height,
                        uniform int n,
                        uniform int * uniform outbuffer)   // packed 0xRRGGBB per pixel
{
    uniform int MAX_ITERS = 100;
    uniform float TOL = 1e-6f;
    uniform float TOL2 = TOL * TOL;

    uniform float invW = 1.0f / (float)max(1, width - 1);
    uniform float invH = 1.0f / (float)max(1, height - 1);

    foreach (y = 0 ... height, x = 0 ... width) {
        // Map pixel (x,y) -> complex plane ([-2,2] x [-2,2])
        float re = (float)x * invW * 4.0f - 2.0f;
        float im = (float)y * invH * 4.0f - 2.0f;
        Complex z = C(re, im);

        int  iter = 0;
        int  rootIndex = -1;
        bool converged = false;

        // Newton iterations: z <- z - f(z)/f'(z), with f(z) = z^n - 1
        for (iter = 0; iter < MAX_ITERS; ++iter) {
            Complex fz = C(powc(z, n).re - 1.0f, powc(z, n).im); // f(z) = z^n - 1
            Complex dfz = derivative(z, n);                        // f'(z)

            // Guard against tiny derivative to avoid huge steps
            if (abs2(dfz) < 1e-30f) break;

            z = C(z.re - divc(fz, dfz).re, z.im - divc(fz, dfz).im);

            // Check convergence to one of the n roots: exp(i*2πk/n)
            for (uniform int k = 0; k < n; ++k) {
                uniform float ang = 2.0f * 3.14159265358979323846f * (float)k / (float)n;
                Complex rk = C(cos(ang), sin(ang));
                if (dist2(z, rk) < TOL2) {
                    rootIndex = k;
                    converged = true;
                    break;
                }
            }
            if (converged) break;
        }

        // Colouring: hue by root index (procedural), brightness by speed
        int r = 0, g = 0, b = 0; // varying
        if (rootIndex >= 0) {
            float shade = 0.3f + 0.7f * (1.0f - (float)iter / (float)MAX_ITERS);
            float ang = 2.0f * 3.14159265358979323846f * (float)rootIndex / (float)n;

            // Simple wheel-ish palette derived from angle
            float rf = (cos(ang) + 1.0f) * 127.5f * shade;
            float gf = (sin(ang) + 1.0f) * 127.5f * shade;
            float bf = (cos(ang + 2.0f * 3.14159265358979323846f / 3.0f) + 1.0f) * 127.5f * shade;

            r = (int)rf; g = (int)gf; b = (int)bf;
        }

        // Store 0xRRGGBB (scatter)
        int idx = y * width + x;
        outbuffer[idx] = (r << 16) | (g << 8) | b;
    }
}