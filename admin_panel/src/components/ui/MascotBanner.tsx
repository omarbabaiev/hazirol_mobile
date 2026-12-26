import React from 'react';

export type IziMood =
  | 'wave'
  | 'study'
  | 'star'
  | 'read'
  | 'sleep'
  | 'celebrate'
  | 'energy'
  | 'energyEmpty'
  | 'wink'
  | 'face';

const MASCOT_SRC: Record<IziMood, string> = {
  wave: '/assets/images/izi_map_wave.png',
  study: '/assets/images/mascot_fox_study.png',
  star: '/assets/images/izi_map_star.png',
  read: '/assets/images/izi_map_read.png',
  sleep: '/assets/images/izi_map_sleep.png',
  celebrate: '/assets/images/mascot_fox_celebrate.png',
  energy: '/assets/images/izi_energy.png',
  energyEmpty: '/assets/images/izi_energy_empty.png',
  wink: '/assets/images/izi_wink.png',
  face: '/assets/images/izi_face.png',
};

/**
 * Mobile-app faithful Hazır Ol · İzi mascot speech banner.
 * Mirrors `MascotSpeechHeader` from `lib/core/design_system/widgets/`.
 */
export const IziMascotBanner: React.FC<{
  mood: IziMood;
  title: string;
  subtitle: React.ReactNode;
  eyebrow?: string;
  accentColor?: string;
  accentShadow?: string;
  actions?: React.ReactNode;
  rightArt?: React.ReactNode;
  compact?: boolean;
}> = ({
  mood,
  title,
  subtitle,
  eyebrow,
  accentColor = '#FF8D22',
  accentShadow = '#D96900',
  actions,
  rightArt,
  compact = false,
}) => {
  return (
    <div
      className={`relative overflow-hidden rounded-[26px] border-2 flex flex-wrap items-center justify-between gap-4 ${
        compact ? 'px-5 py-4' : 'px-5 py-5 sm:px-6 sm:py-5'
      }`}
      style={{
        background: `linear-gradient(125deg, ${accentColor}1E 0%, var(--bg-surface) 58%, ${accentColor}0D 100%)`,
        borderColor: `${accentColor}55`,
        boxShadow: `0 4px 0 ${accentShadow}33`,
      }}
    >
      {/* Subtle Duolingo glossy top sparkle */}
      <div
        className="pointer-events-none absolute -top-16 -right-16 w-48 h-48 rounded-full opacity-20 blur-2xl"
        style={{ backgroundColor: accentColor }}
      />

      <div className="flex items-center gap-3 sm:gap-5 relative z-10 flex-1 min-w-[min(100%,460px)]">
        {/* Free-standing İzi character — matches HazirolMascot in the mobile app (no square box!) */}
        <div className="relative shrink-0 flex items-end justify-center">
          <img
            src={MASCOT_SRC[mood]}
            alt="İzi maskot"
            className={`${
              compact ? 'w-18 h-18 sm:w-20 sm:h-20' : 'w-22 h-22 sm:w-26 sm:h-26'
            } object-contain izi-float drop-shadow-[0_8px_14px_rgba(0,0,0,0.24)] select-none`}
          />
        </div>

        {/* Duolingo Speech Bubble */}
        <div className="relative rounded-[20px] bg-[var(--bg-surface)] border-2 border-[var(--border-strong)] px-4 py-3 shadow-[0_3px_0_var(--border)] flex-1 min-w-0 max-w-3xl">
          {/* Speech tail pointing left to İzi */}
          <span
            aria-hidden
            className="hidden sm:block absolute -left-[9px] top-1/2 -translate-y-1/2 w-4 h-4 rotate-45 bg-[var(--bg-surface)] border-l-2 border-b-2 border-[var(--border-strong)]"
          />
          {eyebrow && (
            <div
              className="text-[10px] font-bold uppercase tracking-widest mb-0.5"
              style={{ color: accentColor }}
            >
              {eyebrow}
            </div>
          )}
          <h2 className={`${compact ? 'text-lg' : 'text-xl sm:text-2xl'} font-bold leading-tight`}>
            {title}
          </h2>
          <p className="text-xs sm:text-sm text-[var(--muted)] mt-1 leading-snug break-words">
            {subtitle}
          </p>
        </div>
      </div>

      {(actions || rightArt) && (
        <div className="flex flex-wrap items-center gap-2 relative z-10 max-w-full">
          {rightArt}
          {actions}
        </div>
      )}
    </div>
  );
};

export { ExactLeagueCup as LeagueTrophy } from './IziExactArt';

/**
 * 3D circular Duolingo/İzi learning path node for Catalog & Topic Map.
 */
export const IziPathNode: React.FC<{
  kind: 'done' | 'active' | 'locked' | 'chest';
  color: string;
  shadow: string;
  label?: string;
  size?: number;
}> = ({ kind, color, shadow, label, size = 54 }) => {
  const bg = kind === 'locked' ? 'var(--bg-elevated)' : kind === 'chest' ? '#FFBE32' : color;
  const lip = kind === 'locked' ? 'var(--border-strong)' : kind === 'chest' ? '#D39410' : shadow;
  const iconSrc =
    kind === 'chest'
      ? '/assets/icons/izi_daily_chest.svg'
      : kind === 'done'
      ? '/assets/icons/node_check.svg'
      : kind === 'active'
      ? '/assets/icons/node_star.svg'
      : '/assets/icons/node_lock.svg';

  return (
    <div
      className="relative inline-flex items-center justify-center rounded-full shrink-0 transition-transform hover:-translate-y-0.5"
      style={{
        width: size,
        height: size,
        backgroundColor: bg,
        boxShadow: `0 6px 0 ${lip}`,
        border: kind === 'active' ? '3px solid rgba(255,255,255,0.55)' : undefined,
      }}
      title={label}
    >
      {/* Top glossy pill highlight */}
      {kind !== 'locked' && (
        <span
          aria-hidden
          className="absolute top-2 left-1/2 -translate-x-1/2 w-5 h-2 rounded-full bg-white/30"
        />
      )}
      <img
        src={iconSrc}
        alt={kind}
        className={`${kind === 'chest' ? 'w-7 h-7' : 'w-6 h-6 brightness-0 invert'} object-contain relative z-10`}
      />
    </div>
  );
};
