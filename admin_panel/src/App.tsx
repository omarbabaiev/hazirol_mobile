import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  Search,
  Moon,
  Sun,
  Menu,
  X,
  RotateCcw,
} from 'lucide-react';
import { adminApi } from './services';
import type { AdminDashboardSnapshot, AdminStoreState, NavSection } from './types/admin';
import { Badge, Modal, ToastHost, type ToastItem } from './components/ui/Primitives';
import { TactileButton } from './components/ui/TactileButton';
import { CommandPalette } from './components/ui/CommandPalette';
import { DashboardView } from './views/DashboardView';
import { CatalogView } from './views/CatalogView';
import { QuestionsView } from './views/QuestionsView';
import { ExamsView } from './views/ExamsView';
import { EssaysView } from './views/EssaysView';
import { ReportsSupportView } from './views/ReportsSupportView';
import { UsersView } from './views/UsersView';
import { EconomyView } from './views/EconomyView';
import { GamificationSocialView } from './views/GamificationSocialView';
import { NotificationsView } from './views/NotificationsView';
import { SystemAuditView } from './views/SystemAuditView';

interface NavDef {
  id: NavSection;
  label: string;
  group: string;
  svgIcon: string;
  tileBg: string;
  tileShadow: string;
  badgeKey?: 'essays' | 'reports' | 'fraud';
}

const NAV_ITEMS: NavDef[] = [
  { id: 'dashboard', label: 'İcmal', group: 'Əsas', svgIcon: '/assets/icons/nav_home.svg', tileBg: '#FF8D22', tileShadow: '#D96900' },
  { id: 'catalog', label: 'Kataloq & Xəritə', group: 'Tədris', svgIcon: '/assets/icons/nav_subjects_active.svg', tileBg: '#58CC02', tileShadow: '#46A302' },
  { id: 'questions', label: 'Sual Bankı', group: 'Tədris', svgIcon: '/assets/icons/node_book.svg', tileBg: '#7C3AED', tileShadow: '#5B21B6' },
  { id: 'exams', label: 'Sınaqlar (DİM)', group: 'Tədris', svgIcon: '/assets/icons/star_filled.svg', tileBg: '#FFBE32', tileShadow: '#D39410' },
  { id: 'essays', label: 'Esse Yoxlanışı', group: 'Keyfiyyət', svgIcon: '/assets/icons/unit_notes.svg', tileBg: '#F97316', tileShadow: '#C2410C', badgeKey: 'essays' },
  { id: 'reports', label: 'Şikayət & Dəstək', group: 'Keyfiyyət', svgIcon: '/assets/icons/feed_bell.svg', tileBg: '#FF4B4B', tileShadow: '#CC3333', badgeKey: 'reports' },
  { id: 'users', label: 'İstifadəçilər', group: 'İdarəetmə', svgIcon: '/assets/icons/nav_profile_active.svg', tileBg: '#1CB0F6', tileShadow: '#1899D6' },
  { id: 'economy', label: 'Almaz & Mağaza', group: 'İdarəetmə', svgIcon: '/assets/icons/diamond.svg', tileBg: '#0EA5E9', tileShadow: '#0369A1' },
  { id: 'gamification', label: 'Oyunlaşdırma', group: 'İdarəetmə', svgIcon: '/assets/icons/nav_leaderboard_active.svg', tileBg: '#CE82FF', tileShadow: '#9333EA' },
  { id: 'notifications', label: 'Bildiriş & Banner', group: 'Əlaqə', svgIcon: '/assets/icons/izi_goal.svg', tileBg: '#EC4899', tileShadow: '#BE185D' },
  { id: 'system', label: 'Sistem & Kontrakt', group: 'Texniki', svgIcon: '/assets/icons/shield_verify.svg', tileBg: '#138C8C', tileShadow: '#096B6B', badgeKey: 'fraud' },
];

export const App: React.FC = () => {
  const [state, setState] = useState<AdminStoreState | null>(null);
  const [dashboard, setDashboard] = useState<AdminDashboardSnapshot | null>(null);
  const [active, setActive] = useState<NavSection>('dashboard');
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [cmdOpen, setCmdOpen] = useState(false);
  const [resetConfirmOpen, setResetConfirmOpen] = useState(false);
  const [dark, setDark] = useState<boolean>(() => {
    const saved = localStorage.getItem('izi_admin_theme');
    return saved ? saved === 'dark' : true; // Match Hazır Ol · İzi mobile app dark theme by default
  });
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const mainScrollRef = useRef<HTMLElement | null>(null);

  useEffect(() => {
    mainScrollRef.current?.scrollTo({ top: 0 });
  }, [active]);

  // Cross-view deep jump params
  const [questionTopicFilter, setQuestionTopicFilter] = useState<string | undefined>();
  const [focusQuestionId, setFocusQuestionId] = useState<string | undefined>();
  const [focusUserId, setFocusUserId] = useState<string | undefined>();

  useEffect(() => {
    document.documentElement.classList.toggle('dark', dark);
    localStorage.setItem('izi_admin_theme', dark ? 'dark' : 'light');
  }, [dark]);

  const notify = useCallback((message: string, type: ToastItem['type'] = 'success') => {
    const id = `${Date.now()}_${Math.random()}`;
    setToasts((prev) => [...prev, { id, message, type }]);
    setTimeout(() => setToasts((prev) => prev.filter((t) => t.id !== id)), 3400);
  }, []);

  const refresh = useCallback(async () => {
    const [nextState, nextDash] = await Promise.all([adminApi.getState(), adminApi.getDashboard()]);
    setState(nextState);
    setDashboard(nextDash);
  }, []);

  useEffect(() => {
    refresh();
  }, [refresh]);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setCmdOpen((v) => !v);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);

  const runAction = useCallback(
    async (fn: () => Promise<unknown>, successMsg: string) => {
      try {
        await fn();
        await refresh();
        notify(successMsg, 'success');
      } catch (err) {
        notify(err instanceof Error ? err.message : 'Xəta baş verdi', 'error');
      }
    },
    [refresh, notify],
  );

  const navigate = (section: NavSection, payload?: string) => {
    if (section === 'questions') {
      setFocusQuestionId(payload);
      if (!payload) setQuestionTopicFilter(undefined);
    } else if (section === 'users') {
      setFocusUserId(payload);
    }
    setActive(section);
    setMobileMenuOpen(false);
  };

  const badgeCounts = useMemo(() => {
    if (!state) return { essays: 0, reports: 0, fraud: 0 };
    return {
      essays: state.essays.filter((e) => e.status === 'PENDING_REVIEW' || e.status === 'IN_REVIEW').length,
      reports: state.reports.filter((r) => r.status === 'OPEN' || r.status === 'IN_PROGRESS').length,
      fraud: state.fraudSignals.filter((f) => f.status === 'OPEN').length,
    };
  }, [state]);

  const groupedNav = useMemo(() => {
    const map = new Map<string, NavDef[]>();
    NAV_ITEMS.forEach((n) => {
      const list = map.get(n.group) ?? [];
      list.push(n);
      map.set(n.group, list);
    });
    return Array.from(map.entries());
  }, []);

  if (!state || !dashboard) {
    return (
      <div className="h-screen flex flex-col items-center justify-center gap-3">
        <img src="/assets/images/izi_wink.png" alt="İzi" className="w-20 h-20 animate-bounce object-contain" />
        <div className="font-bold text-sm text-[var(--muted)]">İzi Admin Studio yüklənir...</div>
      </div>
    );
  }

  const renderSidebar = () => (
    <div className="flex flex-col h-full">
      {/* Brand Header — matching real Hazır Ol · İzi wordmark & mascot */}
      <div className="px-4 py-4 flex items-center justify-between border-b-2 border-[var(--border)]">
        <button onClick={() => navigate('dashboard')} className="flex items-center gap-2.5 cursor-pointer text-left">
          <div className="w-11 h-11 rounded-[16px] bg-gradient-to-b from-[#FFA336] to-[#FF8D22] shadow-[0_4px_0_#D96900] flex items-center justify-center overflow-hidden shrink-0 border border-white/25">
            <img src="/assets/images/izi_wink.png" alt="İzi" className="w-10 h-10 object-contain" />
          </div>
          <div className="flex flex-col">
            <img
              src="/assets/images/izi_word.png"
              alt="hazır ol"
              className="h-5 w-auto object-contain object-left izi-wordmark"
            />
            <div className="mt-1 inline-flex items-center gap-1 text-[10px] font-bold uppercase tracking-widest text-[#FF8D22]">
              <span className="w-1.5 h-1.5 rounded-full bg-[#58CC02]" />
              İzi Admin Studio
            </div>
          </div>
        </button>
        <button
          onClick={() => setMobileMenuOpen(false)}
          className="lg:hidden p-1.5 rounded-xl hover:bg-[var(--bg-elevated)] cursor-pointer"
        >
          <X className="w-5 h-5" />
        </button>
      </div>

      {/* Nav Groups */}
      <nav className="flex-1 overflow-y-auto px-3 py-3 space-y-4">
        {groupedNav.map(([group, items]) => (
          <div key={group}>
            <div className="px-3 mb-1.5 text-[10px] font-bold uppercase tracking-widest text-[var(--muted)]">
              {group}
            </div>
            <div className="space-y-1.5">
              {items.map((item) => {
                const isActive = active === item.id;
                const count = item.badgeKey ? badgeCounts[item.badgeKey] : 0;
                return (
                  <button
                    key={item.id}
                    onClick={() => navigate(item.id)}
                    className={`w-full flex items-center justify-between gap-2 px-2.5 py-2 rounded-2xl text-sm font-bold transition-all cursor-pointer border-2 ${
                      isActive
                        ? 'bg-[#1CB0F6]/15 text-[#0369A1] dark:text-[#7AD7FF] border-[#1CB0F6]/55 shadow-[0_3px_0_rgba(28,176,246,0.32)]'
                        : 'border-transparent text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)]'
                    }`}
                  >
                    <span className="flex items-center gap-2.5 min-w-0">
                      <span
                        className={`w-8 h-8 rounded-xl flex items-center justify-center shrink-0 transition-transform ${
                          isActive ? 'scale-105' : 'opacity-90'
                        }`}
                        style={{
                          backgroundColor: item.tileBg,
                          boxShadow: `0 ${isActive ? 3 : 2}px 0 ${item.tileShadow}`,
                        }}
                      >
                        <img
                          src={item.svgIcon}
                          alt=""
                          className={`w-[18px] h-[18px] object-contain ${
                            item.svgIcon.includes('diamond') || item.svgIcon.includes('star_filled')
                              ? ''
                              : 'brightness-0 invert'
                          }`}
                        />
                      </span>
                      <span className="truncate">{item.label}</span>
                    </span>
                    {count > 0 && (
                      <span className="px-2 py-0.5 rounded-full text-[11px] font-bold bg-[#FF8D22] text-[#131F23] shadow-[0_2px_0_#D96900] shrink-0">
                        {count}
                      </span>
                    )}
                  </button>
                );
              })}
            </div>
          </div>
        ))}
      </nav>

      {/* Footer Actor Card */}
      <div className="p-3 border-t-2 border-[var(--border)]">
        <div className="rounded-2xl bg-[var(--bg-elevated)] border-2 border-[var(--border)] p-3 flex items-center gap-2.5">
          <div className="w-9 h-9 rounded-xl bg-[#138C8C] text-white font-bold text-xs flex items-center justify-center shrink-0">
            ÖB
          </div>
          <div className="min-w-0 flex-1">
            <div className="text-xs font-bold truncate">{state.actor.name}</div>
            <div className="text-[10px] font-bold text-[#58CC02] truncate">● {state.actor.role} · MFA</div>
          </div>
        </div>
      </div>
    </div>
  );

  const activeNav = NAV_ITEMS.find((n) => n.id === active);

  return (
    <div className="h-screen flex overflow-hidden">
      {/* Desktop Sidebar */}
      <aside className="hidden lg:flex w-66 shrink-0 flex-col bg-[var(--bg-surface)] border-r-2 border-[var(--border)]">
        {renderSidebar()}
      </aside>

      {/* Mobile Sidebar Overlay */}
      {mobileMenuOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex bg-[#07151E]/60 backdrop-blur-[2px]" onClick={() => setMobileMenuOpen(false)}>
          <aside
            className="w-72 max-w-[85vw] h-full bg-[var(--bg-surface)] border-r-2 border-[var(--border)] shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            {renderSidebar()}
          </aside>
        </div>
      )}

      {/* Main Content Shell */}
      <div className="flex-1 flex flex-col min-w-0 overflow-hidden">
        {/* Top Bar */}
        <header className="h-16 px-4 sm:px-6 bg-[var(--bg-surface)] border-b-2 border-[var(--border)] flex items-center justify-between gap-3 shrink-0">
          <div className="flex items-center gap-2.5 min-w-0">
            <button
              onClick={() => setMobileMenuOpen(true)}
              className="lg:hidden p-2 rounded-xl border-2 border-[var(--border)] hover:bg-[var(--bg-elevated)] cursor-pointer"
              aria-label="Menyu"
            >
              <Menu className="w-5 h-5" />
            </button>
            <div className="min-w-0">
              <div className="text-base sm:text-lg font-bold truncate">{activeNav?.label}</div>
            </div>
            <Badge tone="orange" className="hidden xl:inline-flex">
              Mock API
            </Badge>
          </div>

          {/* Mobile-app-style HUD resource pills */}
          <div className="hidden md:flex items-center gap-2">
            <button
              onClick={() => navigate('users')}
              className="flex items-center gap-1.5 px-3 py-1.5 rounded-2xl border-2 border-[#FF8D22]/40 bg-[#FF8D22]/12 hover:bg-[#FF8D22]/18 text-xs font-bold text-[#FF8D22] cursor-pointer transition-colors"
              title="Bugünkü aktiv tələbə"
            >
              <img src="/assets/icons/streak_flame.svg" alt="" className="w-4 h-4" />
              {dashboard.activeLearnersToday.toLocaleString()}
            </button>
            <button
              onClick={() => navigate('economy')}
              className="flex items-center gap-1.5 px-3 py-1.5 rounded-2xl border-2 border-[#1CB0F6]/40 bg-[#1CB0F6]/12 hover:bg-[#1CB0F6]/18 text-xs font-bold text-[#1CB0F6] cursor-pointer transition-colors"
              title="Bugünkü almaz dövriyyəsi"
            >
              <img src="/assets/icons/diamond.svg" alt="" className="w-4 h-4" />
              {dashboard.diamondsCirculatedToday.toLocaleString()}
            </button>
            <button
              onClick={() => navigate('questions')}
              className="flex items-center gap-1.5 px-3 py-1.5 rounded-2xl border-2 border-[#FFBE32]/45 bg-[#FFBE32]/12 hover:bg-[#FFBE32]/18 text-xs font-bold text-[#D39410] dark:text-[#FFD666] cursor-pointer transition-colors"
              title="DİM 2026 sual hazırlığı"
            >
              <img src="/assets/icons/xp_bolt.svg" alt="" className="w-4 h-4" />
              {dashboard.publishedQuestions}/{dashboard.targetDimQuestions}
            </button>
          </div>

          <div className="flex items-center gap-2">
            {/* Cmd+K Search Trigger */}
            <button
              onClick={() => setCmdOpen(true)}
              className="flex items-center gap-2 px-3 py-2 rounded-2xl border-2 border-[var(--border)] bg-[var(--bg-elevated)] hover:border-[var(--border-strong)] text-xs font-bold text-[var(--muted)] cursor-pointer transition-colors"
            >
              <Search className="w-4 h-4" />
              <span className="hidden md:inline">Sürətli axtarış...</span>
              <kbd className="hidden md:inline px-1.5 py-0.5 rounded-md bg-[var(--bg-surface)] border border-[var(--border)] text-[10px]">
                ⌘K
              </kbd>
            </button>

            <button
              onClick={() => setResetConfirmOpen(true)}
              title="Mock datanı sıfırla"
              aria-label="Mock datanı sıfırla"
              className="p-2.5 rounded-2xl border-2 border-[var(--border)] bg-[var(--bg-surface)] hover:bg-[var(--bg-elevated)] text-[var(--muted)] hover:text-[var(--ink)] cursor-pointer transition-colors"
            >
              <RotateCcw className="w-4 h-4" />
            </button>

            <button
              onClick={() => setDark((d) => !d)}
              title={dark ? 'İşıqlı rejim' : 'İzi Qaranlıq rejim'}
              aria-label={dark ? 'İşıqlı rejimə keç' : 'Qaranlıq rejimə keç'}
              className="p-2.5 rounded-2xl border-2 border-[var(--border)] bg-[var(--bg-surface)] hover:bg-[var(--bg-elevated)] text-[var(--ink)] cursor-pointer transition-colors"
            >
              {dark ? <Sun className="w-4 h-4 text-[#FFBE32]" /> : <Moon className="w-4 h-4 text-[#7C3AED]" />}
            </button>
          </div>
        </header>

        {/* Scrollable Workspace */}
        <main ref={mainScrollRef} className="flex-1 overflow-y-auto p-4 sm:p-6 lg:p-7">
          <div className="max-w-[1440px] mx-auto pb-8">
            {active === 'dashboard' && (
              <DashboardView data={dashboard} actorName={state.actor.name} onNavigate={(s) => navigate(s)} />
            )}

            {active === 'catalog' && (
              <CatalogView
                state={state}
                onCreateTrack={(input) => runAction(() => adminApi.createTrack(input), 'Yeni istiqamət yaradıldı')}
                onUpdateTrack={(id, patch) => runAction(() => adminApi.updateTrack(id, patch), 'İstiqamət yeniləndi')}
                onDeleteTrack={(id) => runAction(() => adminApi.deleteTrack(id), 'İstiqamət silindi')}
                onToggleTrack={(id, pub) => runAction(() => adminApi.toggleTrackPublished(id, pub), 'İstiqamət statusu yeniləndi')}
                onCreateSubject={(input) => runAction(() => adminApi.createSubject(input), 'Yeni fənn yaradıldı')}
                onUpdateSubject={(id, patch) => runAction(() => adminApi.updateSubject(id, patch), 'Fənn yeniləndi')}
                onDeleteSubject={(id) => runAction(() => adminApi.deleteSubject(id), 'Fənn silindi')}
                onToggleSubject={(id, pub) => runAction(() => adminApi.toggleSubjectPublished(id, pub), 'Fənn statusu yeniləndi')}
                onToggleTopic={(id, pub) => runAction(() => adminApi.toggleTopicPublished(id, pub), 'Mövzu statusu yeniləndi')}
                onToggleQuiz={(tid, qid, pub) => runAction(() => adminApi.toggleQuizPublished(tid, qid, pub), 'Dərs statusu yeniləndi')}
                onCreateTopic={(input) => runAction(() => adminApi.createTopic(input), 'Yeni mövzu yaradıldı')}
                onUpdateTopic={(id, patch) => runAction(() => adminApi.updateTopic(id, patch), 'Mövzu yeniləndi')}
                onDeleteTopic={(id) => runAction(() => adminApi.deleteTopic(id), 'Mövzu silindi')}
                onMoveTopic={(id, dir) => runAction(() => adminApi.moveTopic(id, dir), 'Mövzu sırası yeniləndi')}
                onCreateQuiz={(tid, input) => runAction(() => adminApi.createQuiz(tid, input), 'Yeni dərs əlavə edildi')}
                onUpdateQuiz={(tid, qid, patch) => runAction(() => adminApi.updateQuiz(tid, qid, patch), 'Dərs yeniləndi')}
                onDeleteQuiz={(tid, qid) => runAction(() => adminApi.deleteQuiz(tid, qid), 'Dərs silindi')}
                onOpenQuestionsForTopic={(topicId) => {
                  setQuestionTopicFilter(topicId);
                  setFocusQuestionId(undefined);
                  setActive('questions');
                }}
              />
            )}

            {active === 'questions' && (
              <QuestionsView
                key={`${questionTopicFilter ?? 'all'}_${focusQuestionId ?? 'none'}`}
                state={state}
                initialTopicFilter={questionTopicFilter}
                initialQuestionId={focusQuestionId}
                onSaveQuestion={(q) => runAction(() => adminApi.saveQuestion(q), q.id ? 'Sual yeniləndi' : 'Yeni sual yaradıldı')}
                onUpdateStatus={(id, s) => runAction(() => adminApi.updateQuestionStatus(id, s), 'Sual statusu yeniləndi')}
                onDelete={(id) => runAction(() => adminApi.deleteQuestion(id), 'Sual silindi')}
                onBulkImport={(items) => runAction(() => adminApi.bulkImportQuestions(items), `${items.length} sual import edildi`)}
              />
            )}

            {active === 'exams' && (
              <ExamsView
                state={state}
                onTogglePublished={(id, pub) => runAction(() => adminApi.toggleExamPublished(id, pub), pub ? 'Sınaq satışa açıldı' : 'Sınaq dayandırıldı')}
                onSaveProduct={(p) => runAction(() => adminApi.saveExamProduct(p), p.id ? 'Sınaq məhsulu yeniləndi' : 'Sınaq məhsulu yaradıldı')}
                onDeleteProduct={(id) => runAction(() => adminApi.deleteExamProduct(id), 'Sınaq məhsulu silindi')}
              />
            )}

            {active === 'essays' && (
              <EssaysView
                state={state}
                onGradeEssay={(id, payload) => runAction(() => adminApi.gradeEssay(id, payload), `Esse qiymətləndirildi (${payload.score}/5 bal)`)}
              />
            )}

            {active === 'reports' && (
              <ReportsSupportView
                state={state}
                onUpdateReport={(id, s, n) => runAction(() => adminApi.updateReportStatus(id, s, n), 'Şikayət yeniləndi')}
                onJumpToQuestion={(qid) => navigate('questions', qid)}
                onAnswerTicket={(id, reply, close) => runAction(() => adminApi.answerTicket(id, reply, close), 'Müraciət cavablandırıldı')}
                onSaveFaq={(faq) => runAction(() => adminApi.saveFaq(faq), 'FAQ yadda saxlanıldı')}
                onToggleFaq={(id, pub) => runAction(() => adminApi.toggleFaqPublished(id, pub), 'FAQ statusu dəyişdirildi')}
                onSaveLegal={(doc) => runAction(() => adminApi.saveLegalDoc(doc), 'Hüquqi sənəd yeniləndi')}
              />
            )}

            {active === 'users' && (
              <UsersView
                key={focusUserId ?? 'users_list'}
                state={state}
                initialUserId={focusUserId}
                onToggleBlock={(id, blocked, reason) => runAction(() => adminApi.toggleUserBlock(id, blocked, reason), blocked ? 'İstifadəçi bloklandı' : 'Blok açıldı')}
                onToggleShadowFlag={(id, flagged) => runAction(() => adminApi.toggleUserShadowFlag(id, flagged), 'Shadow-flag yeniləndi')}
                onAdjustDiamonds={(id, delta, reason, note) => runAction(() => adminApi.adjustUserDiamonds(id, delta, reason, note), 'Almaz balansı yeniləndi')}
                onAdjustXp={(id, delta, note) => runAction(() => adminApi.adjustUserXp(id, delta, note), 'XP yeniləndi')}
                onGrantEntitlement={(id, label, type) => runAction(() => adminApi.grantUserEntitlement(id, label, type), 'İmtiyaz verildi')}
              />
            )}

            {active === 'economy' && (
              <EconomyView
                state={state}
                onUpdateShopItem={(item) => runAction(() => adminApi.updateShopItem(item), 'Mağaza əşyası yeniləndi')}
                onTogglePack={(sku, active) => runAction(() => adminApi.toggleDiamondPack(sku, active), 'Almaz paketi yeniləndi')}
                onSavePromo={(p) => runAction(() => adminApi.savePromoCode(p), 'Promo kod yaradıldı')}
                onTogglePromo={(id, active) => runAction(() => adminApi.togglePromoCode(id, active), 'Promo statusu dəyişdi')}
                onUpdateSettings={(s) => runAction(() => adminApi.updateEconomySettings(s), 'İqtisadiyyat parametrləri yadda saxlanıldı')}
              />
            )}

            {active === 'gamification' && (
              <GamificationSocialView
                state={state}
                onTogglePostHidden={(id, hidden) => runAction(() => adminApi.toggleSocialPostHidden(id, hidden), hidden ? 'Post gizlədildi' : 'Post bərpa edildi')}
              />
            )}

            {active === 'notifications' && (
              <NotificationsView
                state={state}
                onSaveBanner={(b) => runAction(() => adminApi.saveBanner(b), 'Banner yadda saxlanıldı')}
                onToggleBanner={(id, en) => runAction(() => adminApi.toggleBannerEnabled(id, en), 'Banner statusu dəyişdi')}
                onToggleCampaign={(id, en) => runAction(() => adminApi.toggleCampaignEnabled(id, en), 'Kampaniya statusu dəyişdi')}
                onTriggerCampaign={(id) => runAction(() => adminApi.triggerMockCampaign(id), 'Mock kampaniya göndərildi')}
                onSendCustomPush={(p) => runAction(() => adminApi.sendCustomPush(p), 'Xüsusi push (mock) göndərildi')}
              />
            )}

            {active === 'system' && (
              <SystemAuditView
                state={state}
                onUpdateFraud={(id, s) => runAction(() => adminApi.updateFraudSignalStatus(id, s), 'Anti-cheat siqnalı yeniləndi')}
                onResetMock={() => setResetConfirmOpen(true)}
              />
            )}
          </div>
        </main>
      </div>

      <Modal
        open={resetConfirmOpen}
        onClose={() => setResetConfirmOpen(false)}
        title="Mock məlumatları sıfırla?"
        subtitle="Bu əməliyyat lokal yaddaşdakı bütün redaktələri ilkin nümunə vəziyyətinə qaytaracaq."
        maxWidthClass="max-w-md"
      >
        <div className="space-y-4">
          <p className="text-sm text-[var(--muted)]">
            Yaratdığınız suallar, esselər, bannerlər, promo kodlar və balans dəyişiklikləri geri qaytarılmadan sıfırlanacaq.
          </p>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setResetConfirmOpen(false)}>
              Ləğv et
            </TactileButton>
            <TactileButton
              variant="danger"
              icon={<RotateCcw className="w-4 h-4" />}
              onClick={async () => {
                setResetConfirmOpen(false);
                await runAction(() => adminApi.resetMockData(), 'Mock məlumatlar ilkin vəziyyətə qaytarıldı');
              }}
            >
              Bəli, sıfırla
            </TactileButton>
          </div>
        </div>
      </Modal>

      <CommandPalette
        open={cmdOpen}
        onClose={() => setCmdOpen(false)}
        state={state}
        navItems={NAV_ITEMS.map(({ id, label, group }) => ({ id, label, group }))}
        onNavigate={navigate}
      />
      <ToastHost toasts={toasts} onDismiss={(id) => setToasts((prev) => prev.filter((t) => t.id !== id))} />
    </div>
  );
};
export default App;
