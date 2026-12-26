import React, { useMemo, useState } from 'react';
import { Search, ShieldAlert, Ban, CheckCircle2, Gift, Crown, Zap, Flame } from 'lucide-react';
import { DuoCard, Badge, Drawer, Modal, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { ExactLeagueCup } from '../components/ui/IziExactArt';
import { TactileButton } from '../components/ui/TactileButton';
import { LEAGUES, OUTFIT_LABELS, outfitRequiredXp } from '../data/constants';
import type { AdminStoreState, AdminUser, DiamondTxReason } from '../types/admin';

interface UsersViewProps {
  state: AdminStoreState;
  initialUserId?: string;
  onToggleBlock: (userId: string, blocked: boolean, reason: string) => Promise<void>;
  onToggleShadowFlag: (userId: string, flagged: boolean) => Promise<void>;
  onAdjustDiamonds: (userId: string, delta: number, reason: DiamondTxReason, note: string) => Promise<void>;
  onAdjustXp: (userId: string, delta: number, note: string) => Promise<void>;
  onGrantEntitlement: (userId: string, label: string, type: 'SUBSCRIPTION' | 'EXAM_VARIANT' | 'BUNDLE') => Promise<void>;
}

export const UsersView: React.FC<UsersViewProps> = ({
  state,
  initialUserId,
  onToggleBlock,
  onToggleShadowFlag,
  onAdjustDiamonds,
  onAdjustXp,
  onGrantEntitlement,
}) => {
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('ALL');
  const [selectedId, setSelectedId] = useState<string | null>(initialUserId ?? null);

  const [diamondDelta, setDiamondDelta] = useState(50);
  const [diamondNote, setDiamondNote] = useState('Dəstək kompensasiyası');
  const [xpDelta, setXpDelta] = useState(50);
  const [grantLabel, setGrantLabel] = useState('Ümumi sınaq #1 (DİM 2026)');
  const [blockModalOpen, setBlockModalOpen] = useState(false);
  const [blockReason, setBlockReason] = useState('Şübhəli aktivlik / dəstək yoxlaması');

  const selected: AdminUser | null = state.users.find((u) => u.id === selectedId) ?? null;

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return state.users.filter((u) => {
      if (statusFilter === 'FLAGGED' && !u.shadowFlagged) return false;
      if (statusFilter === 'BLOCKED' && u.status !== 'BLOCKED') return false;
      if (statusFilter === 'DELETION' && u.status !== 'PENDING_DELETION') return false;
      if (statusFilter === 'PLUS' && u.subscription === 'FREE') return false;
      if (
        q &&
        !u.displayName.toLowerCase().includes(q) &&
        !u.username.toLowerCase().includes(q) &&
        !u.email.toLowerCase().includes(q)
      ) {
        return false;
      }
      return true;
    });
  }, [state.users, search, statusFilter]);

  const leagueMeta = (tier: AdminUser['leagueTier']) =>
    LEAGUES.find((l) => l.tier === tier) ?? LEAGUES[0];

  return (
    <div className="space-y-5 animate-view">
      <IziMascotBanner
        mood="face"
        eyebrow="Tələbə Bazası & Profillər"
        title="İstifadəçilər & 360° Profil"
        subtitle={
          <>
            Qayda (3.B): Liderlər lövhəsində admin <strong>displayName</strong> = “Ad Soyad” (Flutter modelində <code>UserProfile.fullName</code>; <code>displayName</code> yalnız ilk addır).
          </>
        }
        accentColor="#1CB0F6"
        accentShadow="#1899D6"
        compact
        actions={
          <div className="flex flex-wrap gap-2">
            {([
              { id: 'ALL', label: `Hamısı (${state.users.length})` },
              { id: 'PLUS', label: 'İzi Plus' },
              { id: 'FLAGGED', label: 'Shadow-Flag' },
              { id: 'BLOCKED', label: 'Bloklanmış' },
              { id: 'DELETION', label: 'Silinmə gözləyən' },
            ] as const).map((t) => (
              <TactileButton key={t.id} size="sm" variant={statusFilter === t.id ? 'info' : 'neutral'} onClick={() => setStatusFilter(t.id)}>
                {t.label}
              </TactileButton>
            ))}
          </div>
        }
      />

      <DuoCard className="p-4">
        <div className="relative">
          <Search className="w-4 h-4 text-[var(--muted)] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Ad Soyad, @username və ya e-poçt üzrə axtar..."
            className="duo-input !pl-9"
          />
        </div>
      </DuoCard>

      <DuoCard className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-sm text-left border-collapse">
            <thead>
              <tr className="bg-[var(--bg-elevated)] border-b-2 border-[var(--border)] text-xs font-bold uppercase text-[var(--muted)]">
                <th className="px-4 py-3">Tələbə (displayName)</th>
                <th className="px-4 py-3">Liqa & XP</th>
                <th className="px-4 py-3">Seriya / Enerji</th>
                <th className="px-4 py-3">Almaz</th>
                <th className="px-4 py-3">Plan</th>
                <th className="px-4 py-3">Status</th>
                <th className="px-4 py-3 text-right">Son aktivlik</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[var(--border)]">
              {filtered.map((u) => {
                const league = leagueMeta(u.leagueTier);
                return (
                  <tr
                    key={u.id}
                    onClick={() => setSelectedId(u.id)}
                    className="hover:bg-[var(--bg-elevated)]/70 cursor-pointer transition-colors"
                  >
                    <td className="px-4 py-3.5">
                      <div className="flex items-center gap-3">
                        <div
                          className="w-10 h-10 rounded-2xl text-white font-bold text-xs flex items-center justify-center shrink-0"
                          style={{ backgroundColor: u.avatarColor }}
                        >
                          {u.initials}
                        </div>
                        <div className="min-w-0">
                          <div className="font-bold flex items-center gap-1.5">
                            {u.displayName}
                            {u.shadowFlagged && (
                              <span title="Anti-cheat shadow flag">
                                <ShieldAlert className="w-3.5 h-3.5 text-[#FF4B4B]" />
                              </span>
                            )}
                          </div>
                          <div className="text-xs text-[var(--muted)]">
                            @{u.username} · {u.provider}
                          </div>
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3.5">
                      <div className="flex items-center gap-2">
                        <ExactLeagueCup tier={u.leagueTier} size={36} />
                        <div>
                          <div className="text-xs font-bold leading-none" style={{ color: league.face }}>{league.label}</div>
                          <div className="text-[11px] font-bold text-[var(--muted)] mt-0.5">{u.xp.toLocaleString()} XP</div>
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3.5">
                      <div className="flex items-center gap-2 text-xs font-bold">
                        <span className="inline-flex items-center gap-1 text-[#FF8D22]">
                          <Flame className="w-3.5 h-3.5" /> {u.streak}
                        </span>
                        <span className="inline-flex items-center gap-1 text-[#FFBE32]">
                          <Zap className="w-3.5 h-3.5" /> {u.energy}/{u.maxEnergy}
                        </span>
                      </div>
                    </td>
                    <td className="px-4 py-3.5 font-bold text-[#0277BD] dark:text-[#5AD0FF]">
                      <span className="inline-flex items-center gap-1">
                        <img src="/assets/icons/diamond.svg" alt="" className="w-4 h-4" />
                        {u.diamonds}
                      </span>
                    </td>
                    <td className="px-4 py-3.5">
                      {u.subscription === 'FREE' ? (
                        <Badge tone="slate">Pulsuz</Badge>
                      ) : (
                        <Badge tone="purple">
                          <Crown className="w-3 h-3" /> {u.subscription === 'IZI_PLUS_YEARLY' ? 'Plus İllik' : 'Plus Aylıq'}
                        </Badge>
                      )}
                    </td>
                    <td className="px-4 py-3.5">
                      {u.status === 'BLOCKED' ? (
                        <Badge tone="red">Bloklanıb</Badge>
                      ) : u.status === 'PENDING_DELETION' ? (
                        <Badge tone="gold">Silinmə gözləyir</Badge>
                      ) : (
                        <Badge tone="green">Aktiv</Badge>
                      )}
                    </td>
                    <td className="px-4 py-3.5 text-right text-xs font-semibold text-[var(--muted)]">
                      {formatRelativeTime(u.lastActiveAt)}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </DuoCard>

      {/* 360° User Detail Drawer */}
      <Drawer
        open={Boolean(selected)}
        onClose={() => setSelectedId(null)}
        title={selected ? selected.displayName : ''}
        subtitle={selected ? `@${selected.username} · ${selected.email} · ${selected.devicesCount} aktiv cihaz` : ''}
        widthClass="max-w-2xl"
      >
        {selected && (
          <div className="space-y-5">
            {/* Summary cards */}
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
              <div className="duo-surface-subtle p-3 text-center">
                <div className="text-[11px] font-bold text-[var(--muted)] uppercase">Almaz</div>
                <div className="text-xl font-bold text-[#1CB0F6] mt-0.5">{selected.diamonds}</div>
              </div>
              <div className="duo-surface-subtle p-3 text-center">
                <div className="text-[11px] font-bold text-[var(--muted)] uppercase">Enerji</div>
                <div className="text-xl font-bold text-[#FFBE32] mt-0.5">{selected.energy}/{selected.maxEnergy}</div>
              </div>
              <div className="duo-surface-subtle p-3 text-center">
                <div className="text-[11px] font-bold text-[var(--muted)] uppercase">Seriya</div>
                <div className="text-xl font-bold text-[#FF8D22] mt-0.5">{selected.streak} gün</div>
              </div>
              <div className="duo-surface-subtle p-3 text-center">
                <div className="text-[11px] font-bold text-[var(--muted)] uppercase">Ümumi XP</div>
                <div className="text-xl font-bold text-[#58CC02] mt-0.5">{selected.xp}</div>
              </div>
            </div>

            {/* Avatar JSON (all 13 persisted features from AvatarStyle) & Eligibility Info */}
            <div className="duo-surface-subtle p-4 text-xs space-y-2">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="font-bold">Liqa Uyğunluğu: {selected.leagueEligible ? 'Uyğundur' : 'Gözləyir'} ({selected.completedDistinctQuizzes}/2 fərqli dərs)</span>
                <Badge tone="slate">Gündəlik hədəf: {selected.dailyGoalQuestions} sual</Badge>
              </div>
              <div className="flex flex-wrap items-center gap-2">
                <Badge tone="teal">
                  Kostyum #{selected.avatar.outfit}: {OUTFIT_LABELS[selected.avatar.outfit] ?? 'Naməlum'}
                </Badge>
                {outfitRequiredXp(selected.avatar.outfit) > 0 && (
                  <Badge tone={selected.xp >= outfitRequiredXp(selected.avatar.outfit) ? 'green' : 'red'}>
                    Kilid: ≥{outfitRequiredXp(selected.avatar.outfit)} XP
                  </Badge>
                )}
              </div>
              <div className="space-y-1.5">
                <div className="text-[var(--muted)] font-bold">
                  Avatar JSONB (v{selected.avatar.version}, 13 parametr):
                </div>
                <div className="flex flex-wrap gap-1.5">
                  {([
                    ['look', selected.avatar.look],
                    ['fabric', selected.avatar.fabric],
                    ['skin', selected.avatar.skin],
                    ['shirt', selected.avatar.shirt],
                    ['top', selected.avatar.top],
                    ['eyes', selected.avatar.eyes],
                    ['mouth', selected.avatar.mouth],
                    ['hairColor', selected.avatar.hairColor],
                    ['hair', selected.avatar.hair],
                    ['glasses', selected.avatar.glasses],
                    ['detail', selected.avatar.detail],
                    ['backdrop', selected.avatar.backdrop],
                    ['outfit', selected.avatar.outfit],
                  ] as const).map(([k, v]) => (
                    <code
                      key={k}
                      className="px-2 py-0.5 rounded-lg bg-[var(--bg-surface)] border border-[var(--border)] text-[11px] font-mono whitespace-nowrap"
                    >
                      {k}: {v}
                    </code>
                  ))}
                </div>
              </div>
            </div>

            {/* Diamond Adjustment */}
            <div className="duo-card p-4 space-y-3">
              <div className="flex items-center justify-between">
                <h4 className="font-bold text-sm">Almaz düzəlişi (Double-Entry Ledger)</h4>
                <Badge tone="orange">Two-person tövsiyə</Badge>
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
                <input
                  type="number"
                  value={diamondDelta}
                  onChange={(e) => setDiamondDelta(Number(e.target.value))}
                  className="duo-input"
                />
                <input
                  value={diamondNote}
                  onChange={(e) => setDiamondNote(e.target.value)}
                  placeholder="Səbəb / qeyd"
                  className="duo-input sm:col-span-2"
                />
              </div>
              <div className="flex justify-end">
                <TactileButton
                  size="sm"
                  variant="info"
                  disabled={!Number.isFinite(diamondDelta) || diamondDelta === 0}
                  onClick={() => onAdjustDiamonds(selected.id, diamondDelta, 'ADMIN_ADJUST', diamondNote)}
                >
                  Tətbiq et ({diamondDelta > 0 ? `+${diamondDelta}` : diamondDelta} almaz)
                </TactileButton>
              </div>
            </div>

            {/* XP Adjust & Grant Entitlement */}
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div className="duo-card p-4 space-y-2.5">
                <h4 className="font-bold text-sm">XP Düzəlişi</h4>
                <input type="number" value={xpDelta} onChange={(e) => setXpDelta(Number(e.target.value))} className="duo-input" />
                <TactileButton
                  size="sm"
                  fullWidth
                  variant="primary"
                  disabled={!Number.isFinite(xpDelta) || xpDelta === 0}
                  onClick={() => onAdjustXp(selected.id, xpDelta, 'Admin korreksiyası')}
                >
                  XP yenilə ({xpDelta > 0 ? `+${xpDelta}` : xpDelta})
                </TactileButton>
              </div>
              <div className="duo-card p-4 space-y-2.5">
                <h4 className="font-bold text-sm">İmtiyaz / Sınaq ver</h4>
                <input value={grantLabel} onChange={(e) => setGrantLabel(e.target.value)} className="duo-input" />
                <TactileButton
                  size="sm"
                  fullWidth
                  variant="purple"
                  icon={<Gift className="w-3.5 h-3.5" />}
                  onClick={() => onGrantEntitlement(selected.id, grantLabel, 'EXAM_VARIANT')}
                >
                  Sınaq hədiyyə et
                </TactileButton>
              </div>
            </div>

            {/* Entitlements */}
            <div>
              <h4 className="font-bold text-sm mb-2">Mövcud imtiyazlar ({selected.entitlements.length})</h4>
              {selected.entitlements.length === 0 ? (
                <p className="text-xs text-[var(--muted)]">Hələ heç bir ödənişli imtiyaz yoxdur.</p>
              ) : (
                <div className="space-y-2">
                  {selected.entitlements.map((e) => (
                    <div key={e.id} className="duo-surface-subtle px-3.5 py-2.5 flex items-center justify-between text-xs">
                      <span className="font-bold">{e.label}</span>
                      <Badge tone="teal">{e.source}</Badge>
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* XP History */}
            <div>
              <h4 className="font-bold text-sm mb-2">XP Tarixçəsi ({selected.xpHistory.length})</h4>
              {selected.xpHistory.length === 0 ? (
                <p className="text-xs text-[var(--muted)]">Hələ XP tarixçəsi qeyd olunmayıb.</p>
              ) : (
                <div className="space-y-2">
                  {selected.xpHistory.map((h, i) => (
                    <div key={`${h.date}_${i}`} className="duo-surface-subtle px-3.5 py-2 flex items-center justify-between text-xs gap-2">
                      <div className="min-w-0">
                        <span className="font-bold">{h.date}</span>
                        <span className="text-[var(--muted)]"> · {h.source}</span>
                      </div>
                      <span className={`font-bold shrink-0 ${h.delta >= 0 ? 'text-[#3A8F00] dark:text-[#7CE82C]' : 'text-[#C62828] dark:text-[#FF8080]'}`}>
                        {h.delta >= 0 ? `+${h.delta}` : h.delta} XP
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* Safety Actions */}
            <div className="pt-4 border-t-2 border-[var(--border)] flex flex-wrap justify-between gap-2.5">
              <TactileButton
                size="sm"
                variant={selected.shadowFlagged ? 'success' : 'neutral'}
                icon={<ShieldAlert className="w-3.5 h-3.5" />}
                onClick={() => onToggleShadowFlag(selected.id, !selected.shadowFlagged)}
              >
                {selected.shadowFlagged ? 'Shadow-flag təmizlə' : 'Shadow-flag qoy'}
              </TactileButton>
              <TactileButton
                size="sm"
                variant={selected.status === 'BLOCKED' ? 'success' : 'danger'}
                icon={selected.status === 'BLOCKED' ? <CheckCircle2 className="w-3.5 h-3.5" /> : <Ban className="w-3.5 h-3.5" />}
                onClick={() => {
                  if (selected.status === 'BLOCKED') {
                    void onToggleBlock(selected.id, false, 'Blok açıldı');
                  } else {
                    setBlockModalOpen(true);
                  }
                }}
              >
                {selected.status === 'BLOCKED' ? 'Blokdan çıxar' : 'İstifadəçini blokla'}
              </TactileButton>
            </div>
          </div>
        )}
      </Drawer>

      <Modal
        open={blockModalOpen && Boolean(selected)}
        onClose={() => setBlockModalOpen(false)}
        title="İstifadəçini blokla"
        subtitle={selected ? `${selected.displayName} (@${selected.username}) hesabının bütün aktiv sessiyaları ləğv ediləcək.` : ''}
        maxWidthClass="max-w-md"
      >
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            if (!selected || !blockReason.trim()) return;
            await onToggleBlock(selected.id, true, blockReason.trim());
            setBlockModalOpen(false);
          }}
          className="space-y-4"
        >
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Bloklama səbəbi (audit log)</label>
            <input
              required
              value={blockReason}
              onChange={(e) => setBlockReason(e.target.value)}
              placeholder="Səbəbi qısa qeyd edin..."
              className="duo-input"
            />
          </div>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setBlockModalOpen(false)}>Ləğv et</TactileButton>
            <TactileButton type="submit" variant="danger" disabled={!blockReason.trim()}>
              Bloklamanı təsdiqlə
            </TactileButton>
          </div>
        </form>
      </Modal>
    </div>
  );
};
