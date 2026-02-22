import * as THREE from 'three';

const scene = new THREE.Scene();
const camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
const renderer = new THREE.WebGLRenderer();
renderer.setSize(window.innerWidth, window.innerHeight);
document.body.appendChild(renderer.domElement);

// --- DOM ELEMENTS ---
const valDist = document.getElementById('val-dist');
const valInc = document.getElementById('val-inc');
const lblEH = document.getElementById('lbl-eh');   // Event Horizon
const lblAD = document.getElementById('lbl-ad');   // Accretion Disk
const lblGW = document.getElementById('lbl-gw');   // Gravity Well
const lblDB = document.getElementById('lbl-db');   // Doppler Beaming

// --- ORBIT CONTROLS ---
let radius = 12.0;       
let theta = 0.0;         
let phi = Math.PI / 2.2; 

let isDragging = false;
let previousMouse = { x: 0, y: 0 };

window.addEventListener('mousedown', (e) => {
    isDragging = true;
    previousMouse = { x: e.clientX, y: e.clientY };
});
window.addEventListener('mouseup', () => isDragging = false);
window.addEventListener('mousemove', (e) => {
    if (isDragging) {
        theta -= (e.clientX - previousMouse.x) * 0.005; 
        phi -= (e.clientY - previousMouse.y) * 0.005;   
        phi = Math.max(0.01, Math.min(Math.PI - 0.01, phi)); 
        previousMouse = { x: e.clientX, y: e.clientY };
    }
});

window.addEventListener('wheel', (e) => {
    radius += e.deltaY * 0.01;
    radius = Math.max(3.0, Math.min(30.0, radius)); 
});

// --- 3D to 2D SCREEN PROJECTION MATH ---
// This perfectly mimics the raymarcher math in fragment.glsl
function updateLabels(camPos) {
    const target = new THREE.Vector3(0, 0, 0);
    const forward = new THREE.Vector3().subVectors(target, camPos).normalize();
    const right = new THREE.Vector3().crossVectors(new THREE.Vector3(0, 1, 0), forward).normalize();
    const up = new THREE.Vector3().crossVectors(forward, right).normalize();
    
    const aspect = window.innerWidth / window.innerHeight;

    function projectToScreen(pos3D) {
        const v = new THREE.Vector3().subVectors(pos3D, camPos);
        const z = v.dot(forward);
        if (z <= 0) return null; // Object is behind the camera

        const x = v.dot(right);
        const y = v.dot(up);

        // 1.5 is the Field of View multiplier from the shader
        const uvX = (x / z) * 1.5; 
        const uvY = (y / z) * 1.5; 

        // Convert UV space to HTML Pixel Space
        const screenX = ((uvX / aspect) + 0.5) * window.innerWidth;
        const screenY = (1.0 - (uvY + 0.5)) * window.innerHeight; 
        
        return { x: screenX, y: screenY };
    }

    // Define 3D locations for our labels
    const points = {
        eh: projectToScreen(new THREE.Vector3(0, 0.5, 0)),             // Center (Event Horizon)
        ad: projectToScreen(new THREE.Vector3(5.0, 0, 0)),             // Right side of Accretion Disk
        gw: projectToScreen(new THREE.Vector3(0, -3.5, 0)),            // Bottom of the Gravity Funnel
        db: projectToScreen(new THREE.Vector3().copy(right).multiplyScalar(4.0)) // The side rotating towards us
    };

    // Apply CSS positions
    function applyCSS(element, point) {
        if (point) {
            element.style.opacity = '1';
            element.style.left = `${point.x}px`;
            element.style.top = `${point.y}px`;
        } else {
            element.style.opacity = '0';
        }
    }

    applyCSS(lblEH, points.eh);
    applyCSS(lblAD, points.ad);
    applyCSS(lblGW, points.gw);
    applyCSS(lblDB, points.db);
}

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
        // Spherical Camera Math
        const camX = radius * Math.sin(phi) * Math.sin(theta);
        const camY = radius * Math.cos(phi);
        const camZ = radius * Math.sin(phi) * Math.cos(theta);
        const camPos = new THREE.Vector3(camX, camY, camZ);

        // Update Shader Data
        material.uniforms.uCamPos.value.copy(camPos);
        material.uniforms.uTime.value = time * 0.001;
        
        // Update HTML HUD Telemetry Data
        valDist.innerText = radius.toFixed(2);
        valInc.innerText = (phi * (180 / Math.PI)).toFixed(1);

        // Update Floating Labels
        updateLabels(camPos);

        renderer.render(scene, camera);
        requestAnimationFrame(animate);
    }
    animate(0);
}

window.addEventListener('resize', () => {
    renderer.setSize(window.innerWidth, window.innerHeight);
    location.reload(); 
});

init();