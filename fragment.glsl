precision highp float;
uniform float uTime; // Ensures the grid can animate
uniform vec2 uResolution;
uniform vec3 uCamPos;
varying vec2 vUv;

#define STEPS 800
#define STEP_SIZE 0.05 

// --- PROCEDURAL BACKGROUND & NOISE ---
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

vec3 getSpaceBackground(vec3 rayDir) {
    vec3 bg = vec3(0.0);
    float nebula = fbm(rayDir * 4.0);
    bg += vec3(0.05, 0.08, 0.15) * nebula * 1.2;
    
    float starHash = fract(sin(dot(rayDir, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
    if (starHash > 0.995) bg += vec3(1.0, 0.9, 0.8) * (starHash - 0.995) * 200.0; 
    else if (starHash > 0.985) bg += vec3(0.5, 0.7, 1.0) * (starHash - 0.985) * 50.0;  
    return bg;
}

void main() {
    vec2 uv = (vUv - 0.5) * (uResolution.x / uResolution.y);
    
    // Auto-targeting Camera
    vec3 target = vec3(0.0, 0.0, 0.0);
    vec3 forward = normalize(target - uCamPos);
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), forward));
    vec3 up = cross(forward, right);
    vec3 rayDir = normalize(forward * 1.5 + uv.x * right + uv.y * up);
    vec3 rayPos = uCamPos;
    
    vec3 color = vec3(0.0);
    vec3 diskAccum = vec3(0.0);
    vec3 fabricAccum = vec3(0.0); // New accumulator for the grid
    bool hitEventHorizon = false;

    // --- RAYMARCHING ENGINE ---
    for(int i = 0; i < STEPS; i++) {
        float r = length(rayPos);
        float r_xz = length(rayPos.xz); // Distance from center on the flat XZ plane
        
        // 1. Event Horizon
        if (r < 1.0) {
            hitEventHorizon = true;
            break; 
        }
        
        // 2. Gravitational Lensing 
        vec3 gravityDir = -rayPos / r;
        float deflection = 1.5 / (r * r); 
        rayDir = normalize(rayDir + gravityDir * deflection * STEP_SIZE);
        
        // 3. Volumetric Accretion Disk (Orange Fire)
        float diskDensity = smoothstep(0.15, 0.0, abs(rayPos.y)); 
        if (r > 1.5 && r < 7.0 && diskDensity > 0.0) {
            float radialFalloff = smoothstep(7.0, 1.5, r);
            vec3 rotationDir = normalize(vec3(-rayPos.z, 0.0, rayPos.x));
            float doppler = dot(rayDir, rotationDir); 
            float beaming = pow(1.0 + doppler * 0.6, 3.0); 
            
            vec3 fireColor = vec3(1.0, 0.45, 0.1); 
            diskAccum += fireColor * diskDensity * radialFalloff * beaming * 0.015;
        }
        
        // 4. THE SPACETIME FABRIC (Neon Blue Gravity Well)
        // Mathematically define the funnel shape: it drops lower as r_xz gets smaller
        float expectedY = -2.5 - (2.0 / (r_xz + 0.1)); 
        
        // Check if the light ray is passing through the fabric's surface
        float fabricDensity = smoothstep(0.15, 0.0, abs(rayPos.y - expectedY));
        
        if (r > 1.0 && r < 20.0 && fabricDensity > 0.0) {
            // Create a glowing grid using polar coordinates
            // `uTime` makes the rings flow endlessly into the black hole!
            float rings = sin(r_xz * 4.0 - uTime * 3.0); 
            float radials = sin(atan(rayPos.z, rayPos.x) * 24.0);
            
            // Combine rings and radials into sharp lines
            float gridPattern = smoothstep(0.85, 1.0, max(rings, radials));
            float fabricFalloff = smoothstep(20.0, 3.0, r); 
            
            vec3 neonColor = vec3(0.0, 0.5, 1.0); // Cyberpunk Cyan
            
            // Accumulate the neon grid light
            fabricAccum += neonColor * gridPattern * fabricDensity * fabricFalloff * 0.025;
        }
        
        rayPos += rayDir * STEP_SIZE;
    }
    
    // --- COMPOSITION ---
    if (hitEventHorizon) {
        color = vec3(0.0); // Pure black shadow
    } else {
        color = getSpaceBackground(rayDir); // Distorted stars
    }
    
    // Add the accumulated disk and fabric light over the top
    color += diskAccum + fabricAccum;
    
    // Tonemapping
    color = color / (1.0 + color); 
    
    gl_FragColor = vec4(color, 1.0);
}