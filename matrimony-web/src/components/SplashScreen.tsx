import React, { useEffect, useRef } from 'react';

interface Vec3 {
  x: number;
  y: number;
  z: number;
}

function rotateY(v: Vec3, angle: number): Vec3 {
  const c = Math.cos(angle);
  const s = Math.sin(angle);
  return { x: v.x * c + v.z * s, y: v.y, z: -v.x * s + v.z * c };
}

function rotateX(v: Vec3, angle: number): Vec3 {
  const c = Math.cos(angle);
  const s = Math.sin(angle);
  return { x: v.x, y: v.y * c - v.z * s, z: v.y * s + v.z * c };
}

function sub(a: Vec3, b: Vec3): Vec3 {
  return { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z };
}

function cross(a: Vec3, b: Vec3): Vec3 {
  return {
    x: a.y * b.z - a.z * b.y,
    y: a.z * b.x - a.x * b.z,
    z: a.x * b.y - a.y * b.x,
  };
}

function dot(a: Vec3, b: Vec3): number {
  return a.x * b.x + a.y * b.y + a.z * b.z;
}

function normalize(v: Vec3): Vec3 {
  const len = Math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) || 1;
  return { x: v.x / len, y: v.y / len, z: v.z / len };
}

export const SplashScreen: React.FC = () => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let rafId = 0;
    const start = performance.now();

    const draw = (now: number) => {
      const elapsed = (now - start) / 1000;
      const rotationY = elapsed * 2.1;

      const dpr = window.devicePixelRatio || 1;
      const width = 180;
      const height = 190;
      if (canvas.width !== width * dpr || canvas.height !== height * dpr) {
        canvas.width = width * dpr;
        canvas.height = height * dpr;
      }
      ctx.save();
      ctx.scale(dpr, dpr);
      ctx.clearRect(0, 0, width, height);

      // 1. Draw 3D Ring
      const cx = width / 2;
      const cy = 116;
      const outerR = 58;
      const innerR = 45;

      // Outer metallic ring
      const ringGrad = ctx.createLinearGradient(cx - outerR, cy - outerR, cx + outerR, cy + outerR);
      ringGrad.addColorStop(0, '#F8FAFC');
      ringGrad.addColorStop(0.35, '#CBD5E1');
      ringGrad.addColorStop(0.7, '#94A3B8');
      ringGrad.addColorStop(1, '#E2E8F0');

      ctx.beginPath();
      ctx.arc(cx, cy, outerR, 0, Math.PI * 2);
      ctx.arc(cx, cy, innerR, 0, Math.PI * 2, true);
      ctx.fillStyle = ringGrad;
      ctx.fill();

      // Inner subtle highlight
      ctx.beginPath();
      ctx.arc(cx, cy, (outerR + innerR) / 2, -Math.PI * 0.8, Math.PI * 0.2);
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.7)';
      ctx.lineWidth = 2;
      ctx.stroke();

      // Prong collar at top of ring
      ctx.beginPath();
      ctx.strokeStyle = '#CBD5E1';
      ctx.lineWidth = 2.6;
      ctx.lineCap = 'round';
      ctx.moveTo(cx - 14, cy - outerR + 4);
      ctx.lineTo(cx - 19, cy - outerR - 14);
      ctx.moveTo(cx + 14, cy - outerR + 4);
      ctx.lineTo(cx + 19, cy - outerR - 14);
      ctx.stroke();

      // 2. Draw Rotating 3D Faceted Sky-Blue Diamond
      const dcx = cx;
      const dcy = cy - outerR - 22;
      const scale = 22;
      const sides = 8;
      const tiltX = 0.28;
      const lightDir = normalize({ x: -0.45, y: -0.75, z: 0.55 });

      const table: Vec3[] = [];
      const girdle: Vec3[] = [];
      for (let i = 0; i < sides; i++) {
        const a = (i / sides) * Math.PI * 2;
        table.push(
          rotateX(
            rotateY({ x: 0.52 * Math.cos(a), y: -0.46, z: 0.52 * Math.sin(a) }, rotationY),
            tiltX
          )
        );
        girdle.push(
          rotateX(
            rotateY({ x: 0.95 * Math.cos(a), y: -0.1, z: 0.95 * Math.sin(a) }, rotationY),
            tiltX
          )
        );
      }
      const culet = rotateX(rotateY({ x: 0, y: 0.92, z: 0 }, rotationY), tiltX);

      interface Face {
        verts: Vec3[];
        avgZ: number;
        color: string;
      }
      const faces: Face[] = [];

      const shade = (verts: Vec3[], baseR: number, baseG: number, baseB: number) => {
        const n = normalize(cross(sub(verts[1], verts[0]), sub(verts[2], verts[0])));
        const intensity = Math.max(0.25, Math.min(1, 0.45 + 0.55 * dot(n, lightDir)));
        const r = Math.round(baseR * intensity + 255 * (1 - intensity) * 0.2);
        const g = Math.round(baseG * intensity + 255 * (1 - intensity) * 0.2);
        const b = Math.round(baseB * intensity + 255 * (1 - intensity) * 0.2);
        const avgZ = verts.reduce((acc, v) => acc + v.z, 0) / verts.length;
        faces.push({ verts, avgZ, color: `rgb(${r},${g},${b})` });
      };

      // Table face
      shade(table, 186, 230, 253);

      // Crown & Pavilion facets
      for (let i = 0; i < sides; i++) {
        const next = (i + 1) % sides;
        shade([table[i], table[next], girdle[next], girdle[i]], 56, 189, 248);
        shade([girdle[i], girdle[next], culet], 2, 132, 199);
      }

      faces.sort((a, b) => a.avgZ - b.avgZ);

      for (const f of faces) {
        ctx.beginPath();
        f.verts.forEach((v, idx) => {
          const px = dcx + v.x * scale;
          const py = dcy + v.y * scale;
          if (idx === 0) ctx.moveTo(px, py);
          else ctx.lineTo(px, py);
        });
        ctx.closePath();
        ctx.fillStyle = f.color;
        ctx.fill();
        ctx.strokeStyle = 'rgba(255, 255, 255, 0.45)';
        ctx.lineWidth = 0.7;
        ctx.stroke();
      }

      ctx.restore();
      rafId = requestAnimationFrame(draw);
    };

    rafId = requestAnimationFrame(draw);
    return () => cancelAnimationFrame(rafId);
  }, []);

  return (
    <div
      style={{
        minHeight: '100vh',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'space-between',
        padding: '40px 24px 28px',
        background:
          'radial-gradient(circle at 50% 45%, #FFFFFF 0%, #F4FAFF 55%, #E0F2FE 100%)',
      }}
    >
      <div />
      <div
        style={{
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          gap: 10,
        }}
      >
        <canvas ref={canvasRef} style={{ width: 180, height: 190 }} />
        <div
          style={{
            fontWeight: 800,
            color: '#1B2778',
            fontSize: 24,
            letterSpacing: -0.3,
            textAlign: 'center',
          }}
        >
          Padmashali Matrimony
        </div>
        <div
          style={{
            width: 68,
            height: 3,
            borderRadius: 999,
            background:
              'linear-gradient(90deg, transparent 0%, #F59E0B 50%, transparent 100%)',
          }}
        />
      </div>

      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          fontSize: 12,
          color: '#64748B',
        }}
      >
        <img
          src="/images/bitnology_logo.png"
          alt="Bitnology"
          style={{ width: 18, height: 18, objectFit: 'contain' }}
        />
        <span>Made with Bitnology Solutions</span>
      </div>
    </div>
  );
};
