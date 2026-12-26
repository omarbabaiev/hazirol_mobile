import React, { useEffect, useMemo, useState } from 'react';
import { Search, ArrowRight } from 'lucide-react';
import type { AdminStoreState, NavSection } from '../../types/admin';

interface CommandPaletteProps {
  open: boolean;
  onClose: () => void;
  state: AdminStoreState;
  navItems: { id: NavSection; label: string; group: string }[];
  onNavigate: (section: NavSection, payload?: string) => void;
}

export const CommandPalette: React.FC<CommandPaletteProps> = ({
  open,
  onClose,
  state,
  navItems,
  onNavigate,
}) => {
  const [query, setQuery] = useState('');

  useEffect(() => {
    if (open) setQuery('');
  }, [open]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  const results = useMemo(() => {
    const q = query.trim().toLowerCase();
    const list: { id: string; title: string; subtitle: string; section: NavSection; payload?: string }[] = [];

    navItems.forEach((n) => {
      if (!q || n.label.toLowerCase().includes(q) || n.group.toLowerCase().includes(q)) {
        list.push({ id: `nav_${n.id}`, title: n.label, subtitle: `Bölmə · ${n.group}`, section: n.id });
      }
    });

    if (q.length >= 2) {
      state.users.forEach((u) => {
        if (u.displayName.toLowerCase().includes(q) || u.username.toLowerCase().includes(q) || u.email.toLowerCase().includes(q)) {
          list.push({ id: `usr_${u.id}`, title: u.displayName, subtitle: `İstifadəçi · @${u.username} · ${u.diamonds} almaz`, section: 'users', payload: u.id });
        }
      });
      state.questions.forEach((item) => {
        if (item.id.toLowerCase().includes(q) || item.prompt.toLowerCase().includes(q)) {
          list.push({ id: `q_${item.id}`, title: item.id, subtitle: item.prompt.slice(0, 72), section: 'questions', payload: item.id });
        }
      });
      state.examProducts.forEach((e) => {
        if (e.title.toLowerCase().includes(q)) {
          list.push({ id: `ex_${e.id}`, title: e.title, subtitle: `Sınaq · ${e.questionCount} sual · ${e.priceDiamonds} almaz`, section: 'exams', payload: e.id });
        }
      });
    }

    return list.slice(0, 12);
  }, [query, navItems, state]);

  if (!open) return null;

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Sürətli axtarış"
      className="fixed inset-0 z-[60] flex items-start justify-center pt-[12vh] px-4 bg-[#07151E]/60 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="animate-modal w-full max-w-xl rounded-3xl border-2 border-[var(--border)] bg-[var(--bg-surface)] shadow-2xl overflow-hidden"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center gap-3 px-4 py-3.5 border-b-2 border-[var(--border)]">
          <Search className="w-5 h-5 text-[var(--muted)] shrink-0" />
          <input
            autoFocus
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Bölmə, istifadəçi, sual ID (məs. Q-MAG-003) və ya sınaq axtar..."
            className="w-full bg-transparent text-sm font-semibold outline-none placeholder:text-[var(--muted)]"
          />
          <kbd className="px-2 py-0.5 rounded-lg bg-[var(--bg-elevated)] border border-[var(--border)] text-[11px] font-bold text-[var(--muted)]">
            ESC
          </kbd>
        </div>
        <div className="max-h-[55vh] overflow-y-auto p-2">
          {results.length === 0 ? (
            <div className="py-10 text-center text-sm text-[var(--muted)]">Heç bir nəticə tapılmadı.</div>
          ) : (
            results.map((r) => (
              <button
                key={r.id}
                onClick={() => {
                  onNavigate(r.section, r.payload);
                  onClose();
                }}
                className="w-full flex items-center justify-between gap-3 px-3.5 py-2.5 rounded-2xl text-left hover:bg-[var(--bg-elevated)] cursor-pointer transition-colors"
              >
                <div className="min-w-0">
                  <div className="text-sm font-bold truncate">{r.title}</div>
                  <div className="text-xs text-[var(--muted)] truncate">{r.subtitle}</div>
                </div>
                <ArrowRight className="w-4 h-4 text-[var(--muted)] shrink-0" />
              </button>
            ))
          )}
        </div>
      </div>
    </div>
  );
};
