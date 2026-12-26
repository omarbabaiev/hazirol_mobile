import React from 'react';
import {
  AreaChart,
  Area,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  ResponsiveContainer,
  CartesianGrid,
} from 'recharts';
import {
  BookOpen,
  FileText,
  ShieldCheck,
  ArrowRight,
  CheckCircle2,
  AlertTriangle,
} from 'lucide-react';
import { DuoCard, KpiCard, Badge, ProgressBar, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import type { AdminDashboardSnapshot, NavSection } from '../types/admin';

interface DashboardViewProps {
  data: AdminDashboardSnapshot;
  actorName: string;
  onNavigate: (section: NavSection) => void;
}

export const DashboardView: React.FC<DashboardViewProps> = ({ data, actorName, onNavigate }) => {
  const firstName = actorName.split(' ')[0];

  return (
    <div className="space-y-6 animate-view">
      {/* Hero Banner with Real İzi Mascot & Duolingo Speech Bubble */}
      <IziMascotBanner
        mood="wave"
        eyebrow="Hazır Ol · İzi İdarəetmə Mərkəzi"
        title={`Salam, ${firstName}!`}
        subtitle={
          <>
            Bu gün <strong>{data.activeLearnersToday.toLocaleString()}</strong> tələbə aktivdir.{' '}
            {data.pendingEssays > 0 && (
              <>
                <strong>{data.pendingEssays} esse</strong> yoxlanış gözləyir,{' '}
              </>
            )}
            <strong>{data.openReports} sual şikayəti</strong> açıqdır. Bütün dəyişikliklər yalnız lokal mock yaddaşda saxlanır.
          </>
        }
        actions={
          <>
            <TactileButton
              variant="orange"
              onClick={() => onNavigate('questions')}
              icon={<BookOpen className="w-4 h-4" />}
            >
              Sual əlavə et
            </TactileButton>
            <TactileButton
              variant="success"
              onClick={() => onNavigate('essays')}
              icon={<FileText className="w-4 h-4" />}
            >
              Esseləri yoxla ({data.pendingEssays})
            </TactileButton>
          </>
        }
      />

      {/* Ledger Reconciliation Status Strip with Celebrating İzi */}
      <div
        className={`rounded-[22px] border-2 px-4 py-2.5 flex flex-wrap items-center justify-between gap-3 ${
          data.ledgerDiscrepancy === 0
            ? 'bg-[#58CC02]/12 border-[#58CC02]/45 shadow-[0_3px_0_rgba(70,163,2,0.25)]'
            : 'bg-[#FF4B4B]/10 border-[#FF4B4B]/40'
        }`}
      >
        <div className="flex items-center gap-3">
          {data.ledgerDiscrepancy === 0 ? (
            <img
              src="/assets/images/mascot_fox_celebrate.png"
              alt="İzi təbrik"
              className="w-11 h-11 object-contain shrink-0 -my-1"
            />
          ) : (
            <AlertTriangle className="w-5 h-5 text-[#CC3333] shrink-0" />
          )}
          <div className="text-sm font-bold flex items-center gap-2 flex-wrap">
            <ShieldCheck className="w-4 h-4 text-[#58CC02] shrink-0" />
            <span>Double-entry Almaz Cüzdanı:</span>
            <span className={data.ledgerDiscrepancy === 0 ? 'text-[#3A8F00] dark:text-[#7CE82C]' : 'text-[#CC3333]'}>
              {data.ledgerDiscrepancy === 0
                ? '0 almaz fərq · Tam sağlam (SUM ledger == wallet)'
                : `${data.ledgerDiscrepancy} almaz fərq aşkarlandı!`}
            </span>
          </div>
        </div>
        <button
          onClick={() => onNavigate('economy')}
          className="text-xs font-bold text-[#3A8F00] dark:text-[#7CE82C] hover:underline inline-flex items-center gap-1 cursor-pointer"
        >
          Jurnala bax <ArrowRight className="w-3.5 h-3.5" />
        </button>
      </div>

      {/* KPI Strip with real mobile app SVG icons */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-4">
        <KpiCard
          label="Aktiv Tələbə (Bu gün)"
          value={data.activeLearnersToday.toLocaleString()}
          sublabel={`+${data.activeLearnersDeltaPct}% ötən həftəyə görə`}
          icon={<img src="/assets/icons/streak_flame.svg" alt="" className="w-7 h-7 object-contain" />}
          accentColor="#FF8D22"
          accentBg="rgba(255,141,34,0.16)"
          onClick={() => onNavigate('users')}
        />
        <KpiCard
          label="Dərc Olunmuş Suallar"
          value={`${data.publishedQuestions} / ${data.targetDimQuestions}`}
          sublabel="DİM 2026 · 3 variant hədəfi"
          icon={<img src="/assets/icons/star_filled.svg" alt="" className="w-7 h-7 object-contain" />}
          accentColor="#FFBE32"
          accentBg="rgba(255,190,50,0.18)"
          onClick={() => onNavigate('questions')}
        />
        <KpiCard
          label="Almaz Dövriyyəsi (Bu gün)"
          value={data.diamondsCirculatedToday.toLocaleString()}
          sublabel={`Xərclənən: ${data.diamondsSpentToday.toLocaleString()} almaz`}
          icon={<img src="/assets/icons/diamond.svg" alt="almaz" className="w-7 h-7 object-contain" />}
          accentColor="#1CB0F6"
          accentBg="rgba(28,176,246,0.16)"
          onClick={() => onNavigate('economy')}
        />
        <KpiCard
          label="Gözləyən Esselər"
          value={data.pendingEssays}
          sublabel="DİM 2026 · 0–5 bal rubrikası"
          icon={<img src="/assets/icons/izi_goal.svg" alt="" className="w-7 h-7 object-contain" />}
          accentColor="#F97316"
          accentBg="rgba(249,115,22,0.16)"
          onClick={() => onNavigate('essays')}
        />
        <KpiCard
          label="Sual Şikayətləri"
          value={data.openReports}
          sublabel={`${data.openTickets} açıq dəstək müraciəti`}
          icon={<img src="/assets/icons/feed_bell.svg" alt="" className="w-6 h-6 object-contain brightness-0" />}
          accentColor="#131F23"
          accentBg="#FF4B4B"
          onClick={() => onNavigate('reports')}
        />
        <KpiCard
          label="İzi Plus Abunəçiləri"
          value={data.iziPlusSubscribers}
          sublabel="Aktiv aylıq və illik planlar"
          icon={<img src="/assets/icons/crown.svg" alt="" className="w-7 h-7 object-contain" />}
          accentColor="#CE82FF"
          accentBg="rgba(206,130,255,0.18)"
          onClick={() => onNavigate('economy')}
        />
      </div>

      {/* Charts Row */}
      <div className="grid grid-cols-1 xl:grid-cols-3 gap-5">
        <DuoCard className="p-5 xl:col-span-2">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="text-base font-bold">7-Günlük Öyrənmə Aktivliyi</h3>
              <p className="text-xs text-[var(--muted)]">Adi dərslər və vaxtlı sınaq cəhdləri (Asia/Baku)</p>
            </div>
            <div className="flex items-center gap-3 text-xs font-bold">
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2.5 h-2.5 rounded-full bg-[#58CC02]" /> Dərslər
              </span>
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2.5 h-2.5 rounded-full bg-[#FF8D22]" /> Sınaqlar
              </span>
            </div>
          </div>
          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={data.dailyActivitySeries} margin={{ top: 8, right: 8, left: -18, bottom: 0 }}>
                <defs>
                  <linearGradient id="lessonsGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#58CC02" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#58CC02" stopOpacity={0.02} />
                  </linearGradient>
                  <linearGradient id="examsGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#FF8D22" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#FF8D22" stopOpacity={0.02} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="4 4" stroke="var(--border)" vertical={false} />
                <XAxis dataKey="day" tick={{ fill: 'var(--muted)', fontSize: 12, fontWeight: 600 }} axisLine={false} tickLine={false} />
                <YAxis tick={{ fill: 'var(--muted)', fontSize: 12, fontWeight: 600 }} axisLine={false} tickLine={false} />
                <Tooltip
                  contentStyle={{
                    backgroundColor: 'var(--bg-surface)',
                    border: '2px solid var(--border)',
                    borderRadius: 14,
                    fontWeight: 600,
                    fontSize: 12,
                  }}
                />
                <Area type="monotone" dataKey="lessons" name="Dərslər" stroke="#58CC02" strokeWidth={3} fill="url(#lessonsGrad)" />
                <Area type="monotone" dataKey="exams" name="Sınaqlar" stroke="#FF8D22" strokeWidth={3} fill="url(#examsGrad)" />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </DuoCard>

        <DuoCard className="p-5 flex flex-col justify-between min-w-0">
          <div className="min-w-0">
            <h3 className="text-base font-bold">Almaz Axını (Həftəlik)</h3>
            <p className="text-xs text-[var(--muted)] mb-4">Qazanılan vs Xərclənən</p>
            <div className="h-52 w-full min-w-0">
              <ResponsiveContainer width="100%" height="100%" minWidth={0}>
                <BarChart data={data.economyFlowSeries} margin={{ top: 4, right: 10, left: -12, bottom: 0 }} barCategoryGap="24%">
                  <CartesianGrid strokeDasharray="4 4" stroke="var(--border)" vertical={false} />
                  <XAxis dataKey="name" interval={0} tick={{ fill: 'var(--muted)', fontSize: 10.5, fontWeight: 600 }} axisLine={false} tickLine={false} />
                  <YAxis tick={{ fill: 'var(--muted)', fontSize: 11, fontWeight: 600 }} axisLine={false} tickLine={false} />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: 'var(--bg-surface)',
                      border: '2px solid var(--border)',
                      borderRadius: 14,
                      fontWeight: 600,
                      fontSize: 12,
                    }}
                  />
                  <Bar stackId="flow" dataKey="earned" name="Qazanılan" fill="#1CB0F6" radius={[8, 8, 0, 0]} />
                  <Bar stackId="flow" dataKey="spent" name="Xərclənən" fill="#FF8D22" radius={[8, 8, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>
          <div className="pt-3 border-t-2 border-[var(--border)] flex items-center justify-between text-xs font-bold">
            <span className="text-[#1CB0F6]">● Mənbələr</span>
            <span className="text-[#FF8D22]">● Xərcləmələr</span>
          </div>
        </DuoCard>
      </div>

      {/* Bottom Row: DİM 2026 Readiness + Audit Activity */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-5">
        <DuoCard className="p-5">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="text-base font-bold">DİM 2026 Sual Bankı Hazırlığı</h3>
              <p className="text-xs text-[var(--muted)]">İlk satış hədəfi: 249 unikal sual · 3 variantlı tam bank: 439 sual</p>
            </div>
            <Badge tone="green">Magistratura</Badge>
          </div>
          <div className="space-y-4">
            {data.dimReadiness.map((row) => {
              const readyFirst = row.current >= row.targetFirstRelease;
              return (
                <div key={row.subject} className="space-y-1.5">
                  <div className="flex items-center justify-between text-sm">
                    <span className="font-bold flex items-center gap-2">
                      {row.subject}
                      {readyFirst ? (
                        <CheckCircle2 className="w-4 h-4 text-[#58CC02]" />
                      ) : (
                        <Badge tone="orange">+{row.targetFirstRelease - row.current} lazımdır</Badge>
                      )}
                    </span>
                    <span className="text-xs font-bold text-[var(--muted)]">
                      {row.current} / {row.targetFull3Variants} (İlk hədəf: {row.targetFirstRelease})
                    </span>
                  </div>
                  <ProgressBar value={row.current} max={row.targetFull3Variants} color={row.accent} height={13} />
                </div>
              );
            })}
          </div>
          <div className="mt-5 pt-4 border-t-2 border-[var(--border)] flex items-center justify-between gap-3">
            <span className="text-xs text-[var(--muted)]">
              Qayda: Ödənişli sınaq sualları pulsuz xəritədən ayrı saxlanılır.
            </span>
            <TactileButton size="sm" variant="info" className="whitespace-nowrap shrink-0" onClick={() => onNavigate('exams')}>
              Sınaqları idarə et
            </TactileButton>
          </div>
        </DuoCard>

        <DuoCard className="p-5">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="text-base font-bold">Son Admin Əməliyyatları</h3>
              <p className="text-xs text-[var(--muted)]">
                Dəyişməz audit jurnalı (<code className="px-1 py-0.5 rounded bg-[var(--bg-elevated)] font-mono text-[11px]">admin_audit_log</code>)
              </p>
            </div>
            <button
              onClick={() => onNavigate('system')}
              className="text-xs font-bold text-[#1CB0F6] hover:underline cursor-pointer"
            >
              Hamısına bax
            </button>
          </div>
          <div className="space-y-2.5">
            {data.recentAudit.map((entry) => (
              <div
                key={entry.id}
                className="flex items-start justify-between gap-3 p-3 rounded-2xl bg-[var(--bg-elevated)] border border-[var(--border)]"
              >
                <div className="min-w-0">
                  <div className="flex items-center gap-2 flex-wrap">
                    <Badge tone="slate">{entry.action}</Badge>
                    <span className="text-xs font-bold">{entry.actorName}</span>
                  </div>
                  <p className="text-xs text-[var(--muted)] mt-1 leading-snug">{entry.summary}</p>
                </div>
                <span className="text-[11px] font-semibold text-[var(--muted)] whitespace-nowrap shrink-0">
                  {formatRelativeTime(entry.createdAt)}
                </span>
              </div>
            ))}
          </div>
        </DuoCard>
      </div>
    </div>
  );
};
