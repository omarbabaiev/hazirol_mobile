import React, { useEffect } from 'react';
import { X, CheckCircle2, AlertTriangle, Info } from 'lucide-react';
import { SUBJECT_VISUAL_MAP } from '../../data/constants';
import type { SubjectAccentKey } from '../../types/admin';

export const DuoCard: React.FC<{
  children: React.ReactNode;
  className?: string;
  interactive?: boolean;
  onClick?: () => void;
  style?: React.CSSProperties;
}> = ({ children, className = '', interactive = false, onClick, style }) => (
  <div
    onClick={onClick}
    style={style}
    className={`duo-card ${interactive ? 'duo-card-interactive cursor-pointer' : ''} ${className}`}
  >
    {children}
  </div>
);

export type BadgeTone = 'green' | 'orange' | 'gold' | 'blue' | 'red' | 'purple' | 'teal' | 'slate';

const BADGE_CLASSES: Record<BadgeTone, string> = {
  green: 'bg-[#58CC02]/15 text-[#3A8F00] dark:text-[#7CE82C] border-[#58CC02]/30',
  orange: 'bg-[#FF8D22]/15 text-[#C45900] dark:text-[#FFA955] border-[#FF8D22]/30',
  gold: 'bg-[#FFBE32]/20 text-[#9A6500] dark:text-[#FFD666] border-[#FFBE32]/40',
  blue: 'bg-[#1CB0F6]/15 text-[#0277BD] dark:text-[#5AD0FF] border-[#1CB0F6]/30',
  red: 'bg-[#FF4B4B]/15 text-[#C62828] dark:text-[#FF8080] border-[#FF4B4B]/30',
  purple: 'bg-[#A855F7]/15 text-[#7E22CE] dark:text-[#D8B4FE] border-[#A855F7]/30',
  teal: 'bg-[#138C8C]/15 text-[#096B6B] dark:text-[#5EEAD4] border-[#138C8C]/30',
  slate: 'bg-[var(--bg-elevated)] text-[var(--muted)] border-[var(--border)]',
};

export const Badge: React.FC<{
  children: React.ReactNode;
  tone?: BadgeTone;
  className?: string;
}> = ({ children, tone = 'slate', className = '' }) => (
  <span
    className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-bold border whitespace-nowrap ${BADGE_CLASSES[tone]} ${className}`}
  >
    {children}
  </span>
);

export const DuoSwitch: React.FC<{
  checked: boolean;
  onChange: (next: boolean) => void;
  disabled?: boolean;
  label?: string;
}> = ({ checked, onChange, disabled, label }) => (
  <button
    type="button"
    role="switch"
    aria-checked={checked}
    aria-label={label}
    disabled={disabled}
    onClick={(e) => {
      e.stopPropagation();
      onChange(!checked);
    }}
    className={`relative inline-flex h-7 w-12 shrink-0 cursor-pointer items-center rounded-full border-2 transition-colors duration-150 ${
      checked
        ? 'bg-[#58CC02] border-[#46A302]'
        : 'bg-[var(--bg-elevated)] border-[var(--border-strong)]'
    } ${disabled ? 'opacity-50 cursor-not-allowed' : ''}`}
  >
    <span
      className={`inline-block h-5 w-5 transform rounded-full bg-white shadow-sm transition-transform duration-150 ${
        checked ? 'translate-x-5.5' : 'translate-x-0.5'
      }`}
    />
  </button>
);

export const ProgressBar: React.FC<{
  value: number;
  max: number;
  color?: string;
  height?: number;
}> = ({ value, max, color = '#58CC02', height = 12 }) => {
  const pct = max > 0 ? Math.min(100, Math.round((value / max) * 100)) : 0;
  return (
    <div
      className="w-full overflow-hidden rounded-full bg-[var(--bg-elevated)]"
      style={{ height }}
    >
      <div
        className="h-full rounded-full transition-all duration-300 relative"
        style={{ width: `${pct}%`, backgroundColor: color }}
      >
        <div
          className="absolute left-1.5 right-1.5 top-[2px] rounded-full bg-white/30"
          style={{ height: Math.max(2, Math.floor(height * 0.25)) }}
        />
      </div>
    </div>
  );
};

export const SubjectBadgeIcon: React.FC<{
  accentKey: SubjectAccentKey;
  size?: number;
}> = ({ accentKey, size = 40 }) => {
  const spec = SUBJECT_VISUAL_MAP[accentKey] ?? SUBJECT_VISUAL_MAP.general;
  return (
    <div
      className="inline-flex items-center justify-center rounded-2xl shrink-0"
      style={{
        width: size,
        height: size,
        backgroundColor: spec.color,
        boxShadow: `0 3px 0 ${spec.shadow}`,
      }}
    >
      <img
        src={spec.icon}
        alt={spec.label}
        style={{ width: size * 0.56, height: size * 0.56 }}
        className="object-contain brightness-0 invert"
      />
    </div>
  );
};

export const KpiCard: React.FC<{
  label: string;
  value: string | number;
  sublabel?: string;
  icon: React.ReactNode;
  accentColor: string;
  accentBg: string;
  onClick?: () => void;
}> = ({ label, value, sublabel, icon, accentColor, accentBg, onClick }) => (
  <DuoCard interactive={Boolean(onClick)} onClick={onClick} className="p-4 flex items-center gap-3.5">
    <div
      className="w-12 h-12 rounded-2xl flex items-center justify-center shrink-0"
      style={{ backgroundColor: accentBg, color: accentColor }}
    >
      {icon}
    </div>
    <div className="min-w-0 flex-1">
      <div className="text-xs font-bold uppercase tracking-wide text-[var(--muted)] truncate">
        {label}
      </div>
      <div className="text-2xl font-bold leading-tight mt-0.5">{value}</div>
      {sublabel && <div className="text-xs font-medium text-[var(--muted)] mt-0.5 truncate">{sublabel}</div>}
    </div>
  </DuoCard>
);

export const Modal: React.FC<{
  open: boolean;
  onClose: () => void;
  title: string;
  subtitle?: string;
  maxWidthClass?: string;
  children: React.ReactNode;
}> = ({ open, onClose, title, subtitle, maxWidthClass = 'max-w-xl', children }) => {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  if (!open) return null;
  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label={title}
      className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-[#07151E]/65 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className={`animate-modal w-full ${maxWidthClass} max-h-[90vh] flex flex-col rounded-3xl border-2 border-[var(--border)] bg-[var(--bg-surface)] shadow-2xl overflow-hidden`}
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-start justify-between gap-4 px-6 py-4 border-b-2 border-[var(--border)]">
          <div>
            <h3 className="text-lg font-bold">{title}</h3>
            {subtitle && <p className="text-sm text-[var(--muted)] mt-0.5">{subtitle}</p>}
          </div>
          <button
            onClick={onClose}
            className="p-2 rounded-xl text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)] cursor-pointer transition-colors"
            aria-label="Bağla"
          >
            <X className="w-5 h-5" />
          </button>
        </div>
        <div className="p-6 overflow-y-auto flex-1">{children}</div>
      </div>
    </div>
  );
};

export const Drawer: React.FC<{
  open: boolean;
  onClose: () => void;
  title: string;
  subtitle?: string;
  widthClass?: string;
  children: React.ReactNode;
}> = ({ open, onClose, title, subtitle, widthClass = 'max-w-2xl', children }) => {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  if (!open) return null;
  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label={title}
      className="fixed inset-0 z-50 flex justify-end bg-[#07151E]/60 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className={`animate-drawer w-full ${widthClass} h-full flex flex-col border-l-2 border-[var(--border)] bg-[var(--bg-surface)] shadow-2xl`}
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-start justify-between gap-4 px-6 py-4 border-b-2 border-[var(--border)] shrink-0">
          <div className="min-w-0">
            <h3 className="text-lg font-bold truncate">{title}</h3>
            {subtitle && <p className="text-sm text-[var(--muted)] mt-0.5 truncate">{subtitle}</p>}
          </div>
          <button
            onClick={onClose}
            className="p-2 rounded-xl text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)] cursor-pointer transition-colors shrink-0"
            aria-label="Bağla"
          >
            <X className="w-5 h-5" />
          </button>
        </div>
        <div className="p-6 overflow-y-auto flex-1">{children}</div>
      </div>
    </div>
  );
};

export interface ToastItem {
  id: string;
  message: string;
  type: 'success' | 'error' | 'info';
}

export const ToastHost: React.FC<{
  toasts: ToastItem[];
  onDismiss: (id: string) => void;
}> = ({ toasts, onDismiss }) => (
  <div
    aria-live="polite"
    aria-atomic="false"
    className="fixed bottom-5 right-5 z-[70] flex flex-col gap-2.5 max-w-sm w-full pointer-events-none"
  >
    {toasts.map((t) => {
      const style =
        t.type === 'success'
          ? 'border-[#46A302] bg-[#58CC02] text-[#131F23]'
          : t.type === 'error'
          ? 'border-[#CC3333] bg-[#FF4B4B] text-[#131F23]'
          : 'border-[#1899D6] bg-[#1CB0F6] text-[#131F23]';
      const Icon = t.type === 'success' ? CheckCircle2 : t.type === 'error' ? AlertTriangle : Info;
      return (
        <button
          type="button"
          key={t.id}
          role={t.type === 'error' ? 'alert' : 'status'}
          onClick={() => onDismiss(t.id)}
          className={`pointer-events-auto animate-modal flex items-center gap-2.5 px-4 py-3 rounded-2xl border-b-4 shadow-lg font-bold text-sm text-left cursor-pointer ${style}`}
        >
          <Icon className="w-5 h-5 shrink-0" />
          <span className="flex-1">{t.message}</span>
        </button>
      );
    })}
  </div>
);

export const EmptyState: React.FC<{
  title: string;
  description: string;
  action?: React.ReactNode;
}> = ({ title, description, action }) => (
  <div className="duo-card p-10 flex flex-col items-center text-center gap-3">
    <img src="/assets/images/izi_map_read.png" alt="İzi" className="w-24 h-24 object-contain" />
    <h4 className="text-lg font-bold">{title}</h4>
    <p className="text-sm text-[var(--muted)] max-w-md">{description}</p>
    {action && <div className="mt-2">{action}</div>}
  </div>
);

export function formatRelativeTime(iso: string): string {
  const diffMs = Date.now() - new Date(iso).getTime();
  const min = Math.floor(diffMs / 60_000);
  if (min < 1) return 'indicə';
  if (min < 60) return `${min} dəq əvvəl`;
  const hrs = Math.floor(min / 60);
  if (hrs < 24) return `${hrs} saat əvvəl`;
  const days = Math.floor(hrs / 24);
  return `${days} gün əvvəl`;
}
