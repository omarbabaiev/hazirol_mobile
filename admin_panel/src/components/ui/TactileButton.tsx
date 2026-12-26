import React from 'react';

export type ButtonVariant =
  | 'primary'
  | 'orange'
  | 'success'
  | 'info'
  | 'danger'
  | 'purple'
  | 'teal'
  | 'neutral'
  | 'ghost';

export type ButtonSize = 'sm' | 'md' | 'lg';

interface TactileButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant;
  size?: ButtonSize;
  fullWidth?: boolean;
  icon?: React.ReactNode;
}

// WCAG AA (>= 4.5:1) colors matching Flutter `AppColors.onAccent(background)`
const VARIANT_STYLES: Record<ButtonVariant, React.CSSProperties> = {
  primary: {
    backgroundColor: '#FFBE32',
    color: '#263238',
    boxShadow: '0 4px 0 #D39410',
  },
  orange: {
    backgroundColor: '#FF8D22',
    color: '#131F23',
    boxShadow: '0 4px 0 #D96900',
  },
  success: {
    backgroundColor: '#58CC02',
    color: '#131F23',
    boxShadow: '0 4px 0 #46A302',
  },
  info: {
    backgroundColor: '#1CB0F6',
    color: '#131F23',
    boxShadow: '0 4px 0 #1899D6',
  },
  danger: {
    backgroundColor: '#FF4B4B',
    color: '#131F23',
    boxShadow: '0 4px 0 #CC3333',
  },
  purple: {
    backgroundColor: '#CE82FF',
    color: '#131F23',
    boxShadow: '0 4px 0 #9333EA',
  },
  teal: {
    backgroundColor: '#096B6B',
    color: '#FFFFFF',
    boxShadow: '0 4px 0 #064B4B',
  },
  neutral: {
    backgroundColor: 'var(--bg-surface)',
    color: 'var(--ink)',
    border: '2px solid var(--border)',
    boxShadow: '0 4px 0 var(--border)',
  },
  ghost: {
    backgroundColor: 'transparent',
    color: 'var(--muted)',
    boxShadow: 'none',
  },
};

const SIZE_CLASSES: Record<ButtonSize, string> = {
  sm: 'px-3 py-1.5 text-xs rounded-xl',
  md: 'px-4 py-2.5 text-sm rounded-2xl',
  lg: 'px-6 py-3 text-base rounded-2xl',
};

export const TactileButton: React.FC<TactileButtonProps> = ({
  variant = 'neutral',
  size = 'md',
  fullWidth = false,
  icon,
  children,
  className = '',
  style,
  type = 'button',
  ...rest
}) => {
  return (
    <button
      type={type}
      className={`duo-btn ${SIZE_CLASSES[size]} ${fullWidth ? 'w-full' : ''} ${className}`}
      style={{ ...VARIANT_STYLES[variant], ...style }}
      {...rest}
    >
      {icon && <span className="inline-flex shrink-0">{icon}</span>}
      {children}
    </button>
  );
};
