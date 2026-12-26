import React, { useState } from 'react';
import { Trophy, Award, Sparkles, Heart, Eye, EyeOff, TrendingUp } from 'lucide-react';
import { DuoCard, Badge, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { AchievementCrestArt, ExactLeagueCup, MedalCoinArt } from '../components/ui/IziExactArt';
import { TactileButton } from '../components/ui/TactileButton';
import {
  ACHIEVEMENTS_SUMMARY,
  LEAGUES,
  MEDALS_SUMMARY,
  PERSONAL_RECORDS_SUMMARY,
  SOCIAL_POST_TYPE_LABELS,
} from '../data/constants';
import type { AdminStoreState } from '../types/admin';

interface GamificationSocialViewProps {
  state: AdminStoreState;
  onTogglePostHidden: (postId: string, hidden: boolean) => Promise<void>;
}

export const GamificationSocialView: React.FC<GamificationSocialViewProps> = ({
  state,
  onTogglePostHidden,
}) => {
  const [tab, setTab] = useState<'leagues' | 'achievements' | 'medals' | 'records' | 'social'>('leagues');

  const topLearners = [...state.users]
    .filter((u) => u.leagueEligible && u.status === 'ACTIVE')
    .sort((a, b) => b.weeklyXp - a.weeklyXp);

  return (
    <div className="space-y-5 animate-view">
      <IziMascotBanner
        mood="celebrate"
        eyebrow="Liqa, Nailiyyət & Sosial"
        title="Oyunlaşdırma & İcma"
        subtitle="10 orijinal liqa kuboku • 30×3 real İzi nailiyyət nişanı (90 hədəf) • 12 medal • 18 şəxsi rekord • Sosial lent moderasiyası."
        accentColor="#CE82FF"
        accentShadow="#9333EA"
        compact
        actions={
          <div className="flex flex-wrap gap-2">
            <TactileButton size="sm" variant={tab === 'leagues' ? 'primary' : 'neutral'} icon={<Trophy className="w-3.5 h-3.5" />} onClick={() => setTab('leagues')}>
              10 Liqa
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'achievements' ? 'orange' : 'neutral'} icon={<Sparkles className="w-3.5 h-3.5" />} onClick={() => setTab('achievements')}>
              Nailiyyətlər (30×3)
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'medals' ? 'purple' : 'neutral'} icon={<Award className="w-3.5 h-3.5" />} onClick={() => setTab('medals')}>
              Medallar (12)
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'records' ? 'info' : 'neutral'} icon={<TrendingUp className="w-3.5 h-3.5" />} onClick={() => setTab('records')}>
              Rekordlar (18)
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'social' ? 'teal' : 'neutral'} onClick={() => setTab('social')}>
              Sosial Lent
            </TactileButton>
          </div>
        }
      />

      {tab === 'leagues' && (
        <div className="space-y-5">
          <div className="grid grid-cols-2 sm:grid-cols-5 gap-3.5">
            {LEAGUES.map((l, idx) => (
              <DuoCard
                key={l.tier}
                className="p-4 text-center flex flex-col items-center gap-1.5"
                style={{ borderColor: `${l.face}55` }}
              >
                <div className="text-[10px] font-bold text-[var(--muted)] uppercase">#{idx + 1} · {l.tier}</div>
                <ExactLeagueCup tier={l.tier} size={62} />
                <div className="text-sm font-bold" style={{ color: l.face }}>
                  {l.label}
                </div>
                <div className="text-xs font-bold text-[var(--muted)]">{l.minXp.toLocaleString()} XP+</div>
              </DuoCard>
            ))}
          </div>

          <DuoCard className="p-5">
            <div className="flex flex-wrap items-center justify-between gap-2 mb-4">
              <div>
                <h3 className="font-bold text-base">Həftəlik Reytinq Önizləməsi (Mock)</h3>
                <p className="text-xs text-[var(--muted)]">
                  Backend eligibility qaydası: <strong>2 fərqli dərsi keçmək (≥50%)</strong> • Liqa pilləsi ümumi XP üzrə, sıralama həftəlik XP üzrə (Bakı bazar ertəsi 00:00).
                </p>
              </div>
              <Badge tone="green">displayName = Ad Soyad</Badge>
            </div>
            <div className="mb-3 rounded-xl bg-[#1CB0F6]/10 border border-[#1CB0F6]/30 px-3.5 py-2 text-xs text-[var(--muted)]">
              <strong className="text-[#0277BD] dark:text-[#5AD0FF]">Qeyd (Lokal Tətbiq vs Backend Blueprint):</strong>{' '}
              Hazırkı mobil lokal rejim (<code>local_progress_repository.dart</code>) 2 cəhd edilmiş boş olmayan testi sayır; backend rejimində anti-spam üçün <code>≥50%</code> keçid şərti tətbiq olunur.
            </div>
            <div className="space-y-2.5">
              {topLearners.map((u, idx) => (
                <div
                  key={u.id}
                  className="flex items-center justify-between gap-3 px-4 py-3 rounded-2xl bg-[var(--bg-elevated)] border border-[var(--border)]"
                >
                  <div className="flex items-center gap-3 min-w-0">
                    <span className="w-7 text-center font-bold text-base text-[#FF8D22]">#{idx + 1}</span>
                    <div
                      className="w-9 h-9 rounded-2xl text-white font-bold text-xs flex items-center justify-center shrink-0"
                      style={{ backgroundColor: u.avatarColor }}
                    >
                      {u.initials}
                    </div>
                    <div className="min-w-0">
                      <div className="font-bold text-sm truncate flex items-center gap-2">
                        {u.displayName}
                        {u.shadowFlagged && <Badge tone="red">Shadow-Flag</Badge>}
                      </div>
                      <div className="text-xs text-[var(--muted)]">Seriya: {u.streak} gün • {u.completedDistinctQuizzes} fərqli dərs</div>
                    </div>
                  </div>
                  <div className="text-right shrink-0">
                    <div className="font-bold text-sm text-[#D39410] dark:text-[#FFD666]">{u.weeklyXp} XP</div>
                    <div className="text-[10px] font-bold text-[var(--muted)]">Ümumi: {u.xp.toLocaleString()}</div>
                  </div>
                </div>
              ))}
            </div>
          </DuoCard>
        </div>
      )}

      {tab === 'achievements' && (
        <div className="space-y-4">
          <div className="flex items-center justify-between">
            <span className="font-bold text-sm">Bütün 30 Nailiyyət (Orijinal İzi nişan formaları · 90 hədəf)</span>
            <Badge tone="gold">30 × 3 pillə</Badge>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-3.5">
            {ACHIEVEMENTS_SUMMARY.map((a) => (
              <DuoCard key={a.id} className="p-4 flex items-center gap-3.5">
                <AchievementCrestArt
                  id={a.id}
                  shape={a.shape}
                  primary={a.primary}
                  shadow={a.shadow}
                  icon={a.icon}
                  size={60}
                />
                <div className="min-w-0 flex-1">
                  <div className="flex items-start justify-between gap-2">
                    <span className="font-bold text-sm leading-tight">{a.title}</span>
                    <Badge tone="slate">{a.scope}</Badge>
                  </div>
                  <div className="text-xs text-[var(--muted)] mt-0.5 font-mono truncate">{a.id} · {a.unit}</div>
                  <div className="text-xs font-bold text-[#0277BD] dark:text-[#5AD0FF] mt-1">{a.tiers}</div>
                </div>
              </DuoCard>
            ))}
          </div>
        </div>
      )}

      {tab === 'medals' && (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {MEDALS_SUMMARY.map((m) => (
            <DuoCard key={m.id} className="p-4 flex items-center gap-4">
              <MedalCoinArt accent={m.accent} image={m.image} icon={m.icon} size={74} />
              <div className="min-w-0 flex-1 space-y-1.5">
                <div className="flex items-center justify-between gap-2 flex-wrap">
                  <Badge tone={m.rarity === 'Əfsanəvi' ? 'orange' : m.rarity === 'Epik' ? 'purple' : m.rarity === 'Nadir' ? 'blue' : 'slate'}>
                    {m.rarity}
                  </Badge>
                  <span className="font-mono text-[11px] text-[var(--muted)]">{m.id}</span>
                </div>
                <div className="font-bold text-base leading-tight">{m.title}</div>
                <p className="text-xs text-[var(--muted)] font-semibold">{m.rule}</p>
              </div>
            </DuoCard>
          ))}
        </div>
      )}

      {tab === 'records' && (
        <div className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div>
              <span className="font-bold text-sm">Bütün 18 Şəxsi Rekord (12 gündəlik/ümumi + 6 həftəlik)</span>
              <p className="text-xs text-[var(--muted)] mt-0.5">
                Mənbə: <code>lib/features/profile/personal_records.dart</code> (Greenfield spec-də 17 yazılıb; real tətbiqdə 18 rekord var).
              </p>
            </div>
            <Badge tone="blue">18 rekord</Badge>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-3.5">
            {PERSONAL_RECORDS_SUMMARY.map((rec) => (
              <DuoCard key={rec.id} className="p-4 flex items-center gap-3.5">
                <div
                  className="w-14 h-14 rounded-2xl border-2 flex items-center justify-center shrink-0"
                  style={{ backgroundColor: rec.bg, borderColor: `${rec.color}55` }}
                >
                  <img src={rec.icon} alt={rec.title} className="w-10 h-10 object-contain" />
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-start justify-between gap-2">
                    <span className="font-bold text-sm leading-tight">{rec.title}</span>
                    <Badge tone={rec.scope === 'Həftəlik' ? 'purple' : 'teal'}>{rec.scope}</Badge>
                  </div>
                  <div className="text-[11px] font-mono text-[var(--muted)] mt-0.5">{rec.id}</div>
                  <p className="text-xs text-[var(--muted)] mt-1 leading-snug">{rec.rule}</p>
                </div>
              </DuoCard>
            ))}
          </div>
        </div>
      )}

      {tab === 'social' && (
        <div className="space-y-3">
          {state.socialPosts.map((post) => (
            <DuoCard key={post.id} className={`p-4 flex flex-wrap items-center justify-between gap-4 ${post.hidden ? 'opacity-60' : ''}`}>
              <div className="flex items-center gap-3.5 min-w-0">
                <div
                  className="w-10 h-10 rounded-2xl text-white font-bold text-xs flex items-center justify-center shrink-0"
                  style={{ backgroundColor: post.authorColor }}
                >
                  {post.authorInitials}
                </div>
                <div className="min-w-0">
                  <div className="flex items-center gap-2 flex-wrap">
                    <span className="font-bold text-sm">{post.authorDisplayName}</span>
                    <Badge tone="blue">{SOCIAL_POST_TYPE_LABELS[post.type] ?? post.type}</Badge>
                    {post.hidden && <Badge tone="red">Gizlədilib</Badge>}
                  </div>
                  <p className="text-sm text-[var(--muted)] mt-0.5">{post.summary}</p>
                  <div className="text-xs text-[var(--muted)] mt-1 flex items-center gap-3 font-semibold">
                    <span className="inline-flex items-center gap-1 text-[#CC3333] dark:text-[#FF8080]">
                      <Heart className="w-3.5 h-3.5" /> {post.kudosCount} kudos
                    </span>
                    <span>• {formatRelativeTime(post.createdAt)}</span>
                  </div>
                </div>
              </div>
              <TactileButton
                size="sm"
                variant={post.hidden ? 'success' : 'neutral'}
                icon={post.hidden ? <Eye className="w-3.5 h-3.5" /> : <EyeOff className="w-3.5 h-3.5" />}
                onClick={() => onTogglePostHidden(post.id, !post.hidden)}
              >
                {post.hidden ? 'Bərpa et' : 'Gizlət'}
              </TactileButton>
            </DuoCard>
          ))}
        </div>
      )}
    </div>
  );
};
