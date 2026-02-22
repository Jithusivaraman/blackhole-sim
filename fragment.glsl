precision highp float;
uniform vec2 uResolution;
uniform vec3 uCamPos;
varying vec2 vUv;

#define STEPS 800
#define STEP_SIZE 0.05 

// --- PROCEDURAL BACKGROUND FUNCTIONS ---
float hash(float n) { return fract(sin(n)*43758.5453123); }
float noise(vec3 x) {
    vec3 p = floor(x);
    vec3 f = fract(x);
    f = f*f*(3.0-2.0*f);
    float n = p.x + p.y*157.0 + 113.0*p.z;
    return mix(mix(mix(hash(n+0.0), hash(n+1.0),f.x), mix(hash(n+157.0), hash(n+158.0),f.x),f.y),
               mix(mix(hash(n+113.0), hash(n+114.0),f.x), mix(hash(n+270.0), hash(n+271.0),f.x),f.y),f.z);
}

float fbm(vec3 p) {
    float f = 0.0;
    f += 0.5000 * noise(p); p = p * 2.02;
    f += 0.2500 * noise(p); p = p * 2.03;
    f += 0.1250 * noise(p); p = p * 2.01;
    f += 0.0625 * noise(p);
    return f;
}

// Generates stars and a faint milky way band
vec3 getSpaceBackground(vec3 rayDir) {
    vec3 bg = vec3(0.0);
    
    // 1. Nebula Dust (FBM Noise)
    float nebula = fbm(rayDir * 4.0);
    bg += vec3(0.05, 0.08, 0.15) * nebula * 1.2;
    
    // 2. Stars
    float starHash = fract(sin(dot(rayDir, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
    if (starHash > 0.995) {
        bg += vec3(1.0, 0.9, 0.8) * (starHash - 0.995) * 200.0; // Bright white/yellow stars
    } else if (starHash > 0.985) {
        bg += vec3(0.5, 0.7, 1.0) * (starHash - 0.985) * 50.0;  // Faint blue stars
    }
    
    return bg;
}

void main() {
    vec2 uv = (vUv - 0.5) * (uResolution.x / uResolution.y);
    
    vec3 target = vec3(0.0, 0.0, 0.0);
    vec3 forward = normalize(target - uCamPos);
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), forward));
    vec3 up = cross(forward, right);
    
    vec3 rayDir = normalize(forward * 1.5 + uv.x * right + uv.y * up);
    vec3 rayPos = uCamPos;
    
    vec3 color = vec3(0.0);
    vec3 diskAccum = vec3(0.0);
    bool hitEventHorizon = false;

    for(int i = 0; i < STEPS; i++) {
        float r = length(rayPos);
        
        if (r < 1.0) {
            hitEventHorizon = true;
            break; 
        }
        
        vec3 gravityDir = -rayPos / r;
        float deflection = 1.5 / (r * r); 
        rayDir = normalize(rayDir + gravityDir * deflection * STEP_SIZE);
        
        float verticalDensity = smoothstep(0.15, 0.0, abs(rayPos.y)); 
        
        if (r > 1.5 && r < 7.0 && verticalDensity > 0.0) {
            float radialFalloff = smoothstep(7.0, 1.5, r);
            
            vec3 rotationDir = normalize(vec3(-rayPos.z, 0.0, rayPos.x));
            float doppler = dot(rayDir, rotationDir); 
            
            float beaming = pow(1.0 + doppler * 0.6, 3.0); 
            vec3 fireColor = vec3(1.0, 0.45, 0.1); 
            
            diskAccum += fireColor * verticalDensity * radialFalloff * beaming * 0.015;
        }
        
        rayPos += rayDir * STEP_SIZE;
    }
    
    // --- COMPOSITION ---
    if (hitEventHorizon) {
        color = vec3(0.0); // The black hole shadow
    } else {
        // Render the background using the completely warped ray direction!
        color = getSpaceBackground(rayDir);
    }
    
    // Add the glowing disk on top
    color += diskAccum;
    
    // Tonemapping to keep the colors cinematic and prevent harsh white clipping
    color = color / (1.0 + color); 
    
    gl_FragColor = vec4(color, 1.0);
}