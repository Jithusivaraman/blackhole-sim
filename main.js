import * as THREE from 'three';

const scene = new THREE.Scene();
const camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
const renderer = new THREE.WebGLRenderer();
renderer.setSize(window.innerWidth, window.innerHeight);
document.body.appendChild(renderer.domElement);

// --- ORBIT CONTROLS SETUP ---
let radius = 12.0;       // Distance from black hole (Zoom)
let theta = 0.0;         // Left/Right rotation
let phi = Math.PI / 2.2; // Up/Down rotation (Start slightly above the disk)

let isDragging = false;
let previousMouse = { x: 0, y: 0 };

// Mouse Interaction
window.addEventListener('mousedown', (e) => {
    isDragging = true;
    previousMouse = { x: e.clientX, y: e.clientY };
});
window.addEventListener('mouseup', () => isDragging = false);
window.addEventListener('mousemove', (e) => {
    if (isDragging) {
        const deltaX = e.clientX - previousMouse.x;
        const deltaY = e.clientY - previousMouse.y;
        
        theta -= deltaX * 0.005; // Pan left/right
        phi -= deltaY * 0.005;   // Pan up/down
        
        // Clamp phi so you don't flip upside down (0 is top-down, PI is bottom-up)
        phi = Math.max(0.01, Math.min(Math.PI - 0.01, phi)); 
        
        previousMouse = { x: e.clientX, y: e.clientY };
    }
});

// Scroll to Zoom
window.addEventListener('wheel', (e) => {
    radius += e.deltaY * 0.01;
    radius = Math.max(3.0, Math.min(30.0, radius)); // Keep between distance 3 and 30
});

async function init() {
    const vsh = await fetch('./vertex.glsl').then(r => r.text());
    const fsh = await fetch('./fragment.glsl').then(r => r.text());

    const material = new THREE.ShaderMaterial({
        uniforms: {
            uTime: { value: 0 },
            uResolution: { value: new THREE.Vector2(window.innerWidth, window.innerHeight) },
            uCamPos: { value: new THREE.Vector3() }
        },
        vertexShader: vsh,
        fragmentShader: fsh
    });

    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), material);
    scene.add(mesh);

    function animate(time) {
        // Convert Spherical to Cartesian coordinates
        const camX = radius * Math.sin(phi) * Math.sin(theta);
        const camY = radius * Math.cos(phi);
        const camZ = radius * Math.sin(phi) * Math.cos(theta);
        const camPos = new THREE.Vector3(camX, camY, camZ);

        material.uniforms.uCamPos.value.copy(camPos);
        material.uniforms.uTime.value = time * 0.001;
        
        renderer.render(scene, camera);
        requestAnimationFrame(animate);
    }
    animate(0);
}

window.addEventListener('resize', () => {
    renderer.setSize(window.innerWidth, window.innerHeight);
    location.reload(); // Quick refresh to fix aspect ratio on resize
});

init();