import React, { useEffect, useRef } from 'react';
import { LEAGUES } from '../../data/constants';
import type { LeagueTier } from '../../types/admin';

/**
 * 100% EXACT port of `LeagueCup` from `lib/features/leaderboard/league_header.dart`.
 * Identical viewBox (0 0 80 104), identical silhouettes, exact teal pedestal, facet highlights & sparkle.
 */
const LEAGUE_PATHS: Record<LeagueTier, string> = {
  BRONZE: 'M14 19 Q14 2 29 8 Q40 14 51 8 Q66 2 66 19 V40 Q66 61 40 70 Q14 61 14 40Z',
  SILVER: 'M17 18 Q17 4 30 9 Q40 14 50 9 Q63 4 63 18 V26 Q77 24 73 38 Q68 58 40 70 Q12 58 7 38 Q3 24 17 26Z',
  GOLD: 'M8 16 Q7 8 15 11 L29 18 L36 7 Q40 1 44 7 L51 18 L65 11 Q73 8 72 16 L67 42 Q64 60 40 70 Q16 60 13 42Z',
  EMERALD: 'M25 5 H55 L70 21 V50 L51 68 H29 L10 50 V21Z',
  DIAMOND: 'M6 26 L21 9 Q23 6 28 6 H52 Q57 6 59 9 L74 26 Q78 30 74 35 L45 68 Q40 73 35 68 L6 35 Q2 30 6 26Z',
  RUBY: 'M40 15 C18 -9 -5 18 13 42 L36 68 Q40 73 44 68 L67 42 C85 18 62 -9 40 15Z',
  SAPPHIRE: 'M40 2 L69 21 L65 52 L40 71 L15 52 L11 21Z',
  AMETHYST: 'M40 2 L54 18 L70 10 L64 52 L40 71 L16 52 L10 10 L26 18Z',
  OBSIDIAN: 'M40 3 L68 13 L75 34 L57 60 L40 72 L23 60 L5 34 L12 13Z',
  IZI: 'M40 1 L52 21 L76 25 L59 43 L63 69 L40 58 L17 69 L21 43 L4 25 L28 21Z',
};

export const ExactLeagueCup: React.FC<{ tier: LeagueTier; size?: number; locked?: boolean }> = ({
  tier,
  size = 54,
  locked = false,
}) => {
  const league = LEAGUES.find((l) => l.tier === tier) ?? LEAGUES[0];
  const rim = locked ? '#39696B' : league.shadow;
  const face = locked ? '#477A7C' : league.face;
  const light = locked ? '#64989B' : league.light;
  const shape = LEAGUE_PATHS[tier];
  const width = Math.round((size * 80) / 104);

  return (
    <svg width={width} height={size} viewBox="0 0 80 104" fill="none" aria-label={league.label}>
      <rect x="16" y="84" width="48" height="18" rx="12" fill={locked ? rim : '#096B6B'} />
      <ellipse cx="40" cy="89" rx="24" ry="11" fill={locked ? face : '#138C8C'} />
      <ellipse cx="40" cy="86" rx="23" ry="10" fill={locked ? light : '#76DAD0'} />
      <ellipse cx="40" cy="84" rx="16" ry="7" fill={rim} />
      <path fill={rim} d="M26 62 H54 Q36 76 52 83 Q40 91 28 83 Q44 76 26 62Z" />
      <path fill={light} d={shape} />
      <path fill={rim} transform="translate(0 4)" d={shape} />
      <path fill={face} transform="translate(6 8) scale(0.85)" d={shape} />
      {locked ? (
        <path fill={rim} d="M36 43 A7 7 0 1 1 44 43 L46 49 Q47 52 44 52 H36 Q33 52 34 49Z" />
      ) : (
        <>
          <path fill={light} d="M40 18 L55 30 L40 62 L25 30Z" />
          <path fill="#FFFFFF" opacity="0.85" d="M40 18 L40 32 L25 30Z" />
          <path fill={rim} opacity="0.45" d="M40 32 L55 30 L40 62Z" />
          <path fill="#FFFFFF" d="M22 16 Q23 24 29 25 Q23 26 22 34 Q21 26 15 25 Q21 24 22 16Z" />
          <path fill={light} d="M32 81 Q40 85 48 81 Q40 90 32 81" />
        </>
      )}
    </svg>
  );
};

/**
 * 100% EXACT port of `Treasure` (`_TreasurePainter`) from `lib/features/shop/diamond_art.dart`.
 * Same 120×96 coordinate space, same gem facets, pouch, sack, chest & royal chest with crown!
 */
export type TreasurePackKind = 'handful' | 'pouch' | 'sack' | 'chest' | 'royal';

export function packKindFromSku(sku: string): TreasurePackKind {
  if (sku.includes('2000')) return 'royal';
  if (sku.includes('800')) return 'chest';
  if (sku.includes('350')) return 'sack';
  if (sku.includes('120')) return 'pouch';
  return 'handful';
}

function drawRoundedRect(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number, color: string) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, r);
  ctx.fill();
}

function drawGlint(ctx: CanvasRenderingContext2D, ox: number, oy: number, r: number, color: string) {
  ctx.save();
  ctx.translate(ox, oy);
  ctx.fillStyle = color;
  for (let i = 0; i < 4; i++) {
    ctx.beginPath();
    ctx.moveTo(0, -r);
    ctx.quadraticCurveTo(r * 0.14, -r * 0.14, r, 0);
    ctx.lineTo(0, 0);
    ctx.closePath();
    ctx.fill();
    ctx.rotate(Math.PI / 2);
  }
  ctx.restore();
}

function drawPolygon(ctx: CanvasRenderingContext2D, pts: [number, number][], color: string) {
  ctx.fillStyle = color;
  ctx.beginPath();
  pts.forEach(([x, y], i) => (i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y)));
  ctx.closePath();
  ctx.fill();
}

function drawGem(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, rotation: number) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(rotation);
  ctx.scale(r / 24, r / 24);

  const traceShape = () => {
    ctx.beginPath();
    ctx.moveTo(-11, -20);
    ctx.lineTo(11, -20);
    ctx.quadraticCurveTo(14, -20, 16, -17);
    ctx.lineTo(23, -7);
    ctx.quadraticCurveTo(25, -4, 22, 0);
    ctx.lineTo(4, 20);
    ctx.quadraticCurveTo(0, 24, -4, 20);
    ctx.lineTo(-22, 0);
    ctx.quadraticCurveTo(-25, -4, -23, -7);
    ctx.lineTo(-16, -17);
    ctx.quadraticCurveTo(-14, -20, -11, -20);
    ctx.closePath();
  };

  traceShape();
  ctx.strokeStyle = '#0074da';
  ctx.lineWidth = 2;
  ctx.stroke();
  ctx.fillStyle = '#0074da';
  ctx.fill();

  ctx.save();
  traceShape();
  ctx.clip();
  drawPolygon(ctx, [[-25, -5], [24, -5], [0, 20]], '#0ebeff');
  drawPolygon(ctx, [[9, -5], [24, -5], [0, 20]], '#008ff2');
  drawPolygon(ctx, [[-10, -5], [10, -5], [0, 20]], '#61eaff');
  ctx.fillStyle = '#54dcff';
  ctx.fillRect(-24, -20, 48, 15);
  drawPolygon(ctx, [[-13, -20], [13, -20], [10, -5], [-10, -5]], '#aeffff');
  drawPolygon(ctx, [[0, -20], [10, -5], [-10, -5]], '#28c8ff');
  drawPolygon(ctx, [[-12, -17], [-5, -17], [-12, -9], [-18, -9]], '#FFFFFF');
  ctx.restore();
  ctx.restore();
}

export const TreasurePackArt: React.FC<{ kind: TreasurePackKind; width?: number }> = ({
  kind,
  width = 112,
}) => {
  const ref = useRef<HTMLCanvasElement | null>(null);
  const height = Math.round(width * 0.8);

  useEffect(() => {
    const canvas = ref.current;
    if (!canvas) return;
    const dpr = Math.max(2, window.devicePixelRatio || 1);
    canvas.width = width * dpr;
    canvas.height = height * dpr;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, width, height);
    const scale = width / 120;
    ctx.scale(scale, scale);

    const gold = '#ffc62d';
    const honey = '#e9870b';
    const shine = '#ffef87';

    // Ground shadow oval
    ctx.fillStyle = 'rgba(3,74,150,0.18)';
    ctx.beginPath();
    ctx.ellipse(60, 82, 51, 8, 0, 0, Math.PI * 2);
    ctx.fill();

    if (kind === 'pouch' || kind === 'sack') {
      const big = kind === 'sack';
      const base = big ? '#8a49ef' : '#ff9c1b';
      const shade = big ? '#5722b5' : '#da5c13';
      const light = big ? '#bb89ff' : '#ffd246';

      ctx.save();
      ctx.translate(60, 83);
      if (!big) ctx.scale(0.85, 0.85);
      ctx.rotate(big ? 0.1 : -0.14);
      ctx.translate(-60, -83);

      const traceSack = () => {
        ctx.beginPath();
        ctx.moveTo(35, 30);
        ctx.quadraticCurveTo(16, 7, 38, 12);
        ctx.quadraticCurveTo(63, 20, 82, 11);
        ctx.quadraticCurveTo(103, 6, 84, 30);
        ctx.bezierCurveTo(112, 55, 108, 84, 76, 84);
        ctx.lineTo(44, 84);
        ctx.bezierCurveTo(12, 84, 9, 55, 35, 30);
        ctx.closePath();
      };

      traceSack();
      ctx.fillStyle = shade;
      ctx.fill();

      ctx.save();
      traceSack();
      ctx.clip();
      ctx.fillStyle = base;
      ctx.beginPath();
      ctx.ellipse(50.5, 46, 42.5, 31, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = light;
      ctx.beginPath();
      ctx.ellipse(33, 50.5, 8, 11.5, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();

      for (let i = 0; i < 3; i++) {
        drawGem(ctx, 39 + i * 21, 19 - (i % 2) * 7, 14, i * 0.42 - 0.45);
      }
      drawRoundedRect(ctx, 29, 23, 62, 13, 6, honey);
      drawRoundedRect(ctx, 29, 22, 62, 10, 5, gold);
      drawRoundedRect(ctx, 34, 23, 34, 4, 2, shine);
      drawGem(ctx, 61, 55, 18, -0.05);
      ctx.restore();

      drawGem(ctx, 91, 74, 15, 0.3);
      if (big) drawGem(ctx, 23, 71, 17, -0.19);
    } else if (kind === 'chest' || kind === 'royal') {
      const royal = kind === 'royal';
      const base = royal ? '#fa435f' : '#9860ff';
      const shadow = royal ? '#ba2148' : '#5921ad';

      drawRoundedRect(ctx, 13, 14, 94, 64, 16, honey);
      drawRoundedRect(ctx, 13, 11, 94, 62, 16, gold);
      drawRoundedRect(ctx, 20, 17, 80, 47, 11, shadow);
      drawRoundedRect(ctx, 24, 21, 72, 43, 9, '#35216e');
      for (let i = 0; i < 5; i++) {
        drawGem(ctx, 22 + i * 19, 40 - (i % 2) * 10, 15, ((i % 3) - 1) * 0.46);
      }
      drawGem(ctx, 61, 34, 20, 0.04);
      drawRoundedRect(ctx, 10, 44, 100, 40, 9, shadow);
      drawRoundedRect(ctx, 10, 41, 100, 36, 8, base);
      drawRoundedRect(ctx, 10, 60, 100, 4, 2, shadow);
      for (const x of [17, 91]) {
        drawRoundedRect(ctx, x, 45, 12, 38, 3, gold);
        drawRoundedRect(ctx, x + 2, 51, 4, 21, 2, shine);
      }
      drawRoundedRect(ctx, 7, 42, 106, 13, 5, honey);
      drawRoundedRect(ctx, 7, 41, 106, 10, 4, gold);
      drawRoundedRect(ctx, 11, 42, 97, 3, 2, shine);
      drawRoundedRect(ctx, 44, 45, 32, 30, 9, honey);
      drawRoundedRect(ctx, 44, 43, 32, 29, 9, gold);
      drawGem(ctx, 60, 58, 12, 0);

      if (royal) {
        ctx.save();
        ctx.translate(90, 18);
        ctx.rotate(0.28);
        drawPolygon(ctx, [[-19, -12], [-8, -4], [0, -17], [8, -4], [19, -12], [15, 7], [-15, 7]], gold);
        drawRoundedRect(ctx, -16, 5, 32, 5, 2, honey);
        for (const [cx, cy] of [[-19, -12], [0, -17], [19, -12]]) {
          ctx.fillStyle = shine;
          ctx.beginPath();
          ctx.arc(cx, cy, 3, 0, Math.PI * 2);
          ctx.fill();
        }
        drawGem(ctx, 0, -1, 6, 0);
        ctx.restore();
        drawGem(ctx, 24, 80, 14, 0.25);
      }
      drawGem(ctx, 100, 76, 17, -0.3);
    } else {
      drawGem(ctx, 39, 59, 23, -0.4);
      drawGem(ctx, 83, 58, 25, 0.35);
      drawGem(ctx, 59, 37, 31, -0.08);
      drawGem(ctx, 64, 71, 15, 0.12);
    }

    drawGlint(ctx, 13, 32, 8, gold);
    drawGlint(ctx, 106, 24, 10, gold);
    drawGlint(ctx, 43, 20, 8, '#FFFFFF');
  }, [kind, width, height]);

  return <canvas ref={ref} style={{ width, height }} className="block mx-auto shrink-0" aria-label={kind} />;
};

/**
 * 100% EXACT port of `AchievementBadgeArt` (`_BadgeCrestPainter`) from
 * `lib/features/achievements/widgets/achievement_badge_art.dart`.
 */
export type BadgeFrameShape = 'shield' | 'hexagon' | 'rosette' | 'medallion';

function crestSvgPath(shape: BadgeFrameShape): string {
  if (shape === 'shield') {
    return 'M50 5 Q71 13 87 15 Q91 16 91 22 L91 49 Q91 79 54 94 Q50 96 46 94 Q9 79 9 49 L9 22 Q9 16 13 15 Q29 13 50 5Z';
  }
  if (shape === 'hexagon') {
    const pts: string[] = [];
    for (let i = 0; i < 6; i++) {
      const a = -Math.PI / 2 + (i * Math.PI) / 3;
      pts.push(`${(50 + 44 * Math.cos(a)).toFixed(1)} ${(50 + 44 * Math.sin(a)).toFixed(1)}`);
    }
    return `M${pts.join(' L')}Z`;
  }
  if (shape === 'rosette') {
    const lobes = 10;
    const cmds: string[] = [];
    for (let i = 0; i < lobes; i++) {
      const a1 = -Math.PI / 2 + i * ((2 * Math.PI) / lobes);
      const aMid = a1 + Math.PI / lobes;
      const a2 = a1 + (2 * Math.PI) / lobes;
      const x1 = 50 + 39 * Math.cos(a1);
      const y1 = 50 + 39 * Math.sin(a1);
      const cx = 50 + 49 * Math.cos(aMid);
      const cy = 50 + 49 * Math.sin(aMid);
      const x2 = 50 + 39 * Math.cos(a2);
      const y2 = 50 + 39 * Math.sin(a2);
      if (i === 0) cmds.push(`M${x1.toFixed(1)} ${y1.toFixed(1)}`);
      cmds.push(`Q${cx.toFixed(1)} ${cy.toFixed(1)} ${x2.toFixed(1)} ${y2.toFixed(1)}`);
    }
    return `${cmds.join(' ')}Z`;
  }
  // medallion (smooth circle)
  return 'M50 6 A44 44 0 1 1 49.9 6Z';
}

export const AchievementCrestArt: React.FC<{
  id: string;
  shape: BadgeFrameShape;
  primary: string;
  shadow: string;
  icon: string;
  size?: number;
}> = ({ id, shape, primary, shadow, icon, size = 64 }) => {
  const path = crestSvgPath(shape);
  const gradId = `crest_grad_${id}`;
  return (
    <div className="relative inline-flex items-center justify-center shrink-0" style={{ width: size, height: size * 1.04 }}>
      <svg viewBox="0 0 100 104" className="w-full h-full">
        <defs>
          <linearGradient id={gradId} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={primary} />
            <stop offset="100%" stopColor={shadow} />
          </linearGradient>
        </defs>
        {/* 3D bottom lip */}
        <path d={path} fill={shadow} transform="translate(0 6)" />
        {/* Outer golden Tier-3 rim */}
        <path d={path} fill="#FFD84D" />
        {/* Main gradient body */}
        <path d={path} fill={`url(#${gradId})`} transform="translate(50 50) scale(0.89) translate(-50 -50)" />
        {/* Inner recessed bowl */}
        <path d={path} fill="rgba(0,0,0,0.22)" transform="translate(50 50) scale(0.73) translate(-50 -50)" />
        {/* Top glossy sheen arc */}
        <path
          d="M28 24 A34 26 0 0 1 56 17"
          stroke="rgba(255,255,255,0.34)"
          strokeWidth="4"
          strokeLinecap="round"
          fill="none"
        />
        {/* Golden sparkles */}
        <path d="M86 8 L88 14 L94 16 L88 18 L86 24 L84 18 L78 16 L84 14Z" fill="#FFF4B8" />
        <path d="M15 17 L16.5 21 L20.5 22.5 L16.5 24 L15 28 L13.5 24 L9.5 22.5 L13.5 21Z" fill="#FFE57F" />
      </svg>
      <img
        src={icon}
        alt=""
        className="absolute object-contain pointer-events-none"
        style={{ width: size * 0.56, height: size * 0.56, marginBottom: size * 0.05 }}
      />
    </div>
  );
};

/**
 * 100% EXACT port of `MedalArt` (`_Face`) from `lib/features/achievements/widgets/medal_art.dart`.
 * Golden coin with İzi mascot front, diagonal shine, sparkle, and corner icon badge!
 */
export const MedalCoinArt: React.FC<{
  accent: string;
  image: string;
  icon: string;
  size?: number;
}> = ({ accent, image, icon, size = 78 }) => {
  return (
    <div
      className="relative rounded-full shrink-0 flex items-center justify-center"
      style={{
        width: size,
        height: size,
        background: 'linear-gradient(135deg, #FFEF91 5%, #FFCD38 36%, #FFB412 69%, #FFE775 94%)',
        boxShadow: `0 ${Math.round(size * 0.06)}px 0 #D58613`,
      }}
    >
      {/* Inner enamel accent circle */}
      <div
        className="relative rounded-full overflow-hidden flex items-end justify-center"
        style={{
          width: size * 0.85,
          height: size * 0.85,
          backgroundColor: accent,
          border: `${Math.max(2, size * 0.024)}px solid #EC9F1A`,
        }}
      >
        {/* Diagonal shine streak */}
        <div
          aria-hidden
          className="absolute inset-0 flex items-center justify-center pointer-events-none"
          style={{ transform: 'rotate(34deg)' }}
        >
          <div className="h-full bg-white/24" style={{ width: size * 0.25 }} />
        </div>
        {/* Real İzi mascot portrait */}
        <img
          src={`/assets/images/${image}.png`}
          alt=""
          className="relative z-10 object-contain"
          style={{ height: size * 0.72 }}
        />
      </div>

      {/* Upper-left sparkle */}
      <svg
        className="absolute pointer-events-none"
        style={{ left: size * 0.08, top: size * 0.1, width: size * 0.19, height: size * 0.19 }}
        viewBox="0 0 24 24"
        fill="#FFFFFF"
      >
        <path d="M12 2 L14.8 9.2 L22 12 L14.8 14.8 L12 22 L9.2 14.8 L2 12 L9.2 9.2Z" />
      </svg>

      {/* Corner goal icon stamp */}
      <div
        className="absolute rounded-full flex items-center justify-center"
        style={{
          right: size * 0.04,
          bottom: size * 0.04,
          width: size * 0.29,
          height: size * 0.29,
          backgroundColor: accent,
          border: `${Math.max(2, size * 0.03)}px solid #FFDA52`,
          boxShadow: '0 2px 4px rgba(0,0,0,0.28)',
        }}
      >
        <img
          src={icon}
          alt=""
          className="object-contain"
          style={{ width: size * 0.17, height: size * 0.17 }}
        />
      </div>
    </div>
  );
};
