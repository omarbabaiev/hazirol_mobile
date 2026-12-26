import type {
  ApiContractEndpoint,
  BannerDeepLink,
  FraudSignal,
  LeagueTier,
  QuestionReportReason,
  ReportStatus,
  SocialPostPreview,
  SubjectAccentKey,
  SupportStatus,
  SupportTicket,
} from '../types/admin';
import type { BadgeFrameShape } from '../components/ui/IziExactArt';

/** Exact port of `AppColors.onAccent` from `lib/core/design_system/app_palette.dart`. */
function hexLuminance(hex: string): number {
  const clean = hex.replace('#', '');
  const full = clean.length === 3 ? clean.split('').map((c) => c + c).join('') : clean;
  if (!/^[0-9a-fA-F]{6}$/.test(full)) return 0.5;
  const r = parseInt(full.slice(0, 2), 16) / 255;
  const g = parseInt(full.slice(2, 4), 16) / 255;
  const b = parseInt(full.slice(4, 6), 16) / 255;
  const toLinear = (c: number) => (c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
  return 0.2126 * toLinear(r) + 0.7152 * toLinear(g) + 0.0722 * toLinear(b);
}

export function contrastRatio(fgHex: string, bgHex: string): number {
  const l1 = hexLuminance(fgHex);
  const l2 = hexLuminance(bgHex);
  return (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05);
}

export function onAccent(backgroundHex: string): string {
  const lum = hexLuminance(backgroundHex);
  const darkLum = hexLuminance('#131F23');
  if ((lum + 0.05) / (darkLum + 0.05) >= 4.5) return '#131F23';
  return 1.05 / (lum + 0.05) >= 4.5 ? '#FFFFFF' : '#000000';
}

export const DEFAULT_REMINDER_TIME_BAKU = '20:00';

/** Exact 20 outfit labels from `lib/features/profile/avatar/avatar_style.dart`. */
export const OUTFIT_LABELS: readonly string[] = [
  'Kostyumsuz',
  'İzi',
  'Məzun',
  'DJ',
  'Kosmonavt',
  'Çempion',
  'Kəlağayı',
  'Çuxa',
  'Araqçın',
  'Ləzgi',
  'Talış',
  'Arxalıq',
  'Qaqa',
  'Bakı retro',
  'Aşıq',
  'Xan',
  'Şahmatçı',
  'Pilot',
  'Futbolçu',
  'Nar',
];

export function outfitRequiredXp(outfitId: number): number {
  if (outfitId === 4) return 250;
  if (outfitId === 5) return 1000;
  return 0;
}

/** Exact 5 in-app report reasons (`question_feedback_actions.dart`) + admin DUPLICATE. */
export const REPORT_REASON_LABELS: Record<QuestionReportReason, string> = {
  WRONG_ANSWER: 'Cavab yanlışdır',
  UNCLEAR_QUESTION: 'Sual aydın deyil',
  TYPO: 'Yazı xətası var',
  BROKEN_MEDIA: 'Şəkil / audio görünmür',
  UNCLEAR_EXPLANATION: 'İzah yanlışdır',
  DUPLICATE: 'Dublikat sual',
};

export const REPORT_STATUS_META: Record<ReportStatus, { label: string; tone: 'orange' | 'blue' | 'green' | 'slate' }> = {
  OPEN: { label: 'Açıq', tone: 'orange' },
  IN_PROGRESS: { label: 'Baxılır', tone: 'blue' },
  RESOLVED: { label: 'Həll olundu', tone: 'green' },
  DISMISSED: { label: 'Rədd edildi', tone: 'slate' },
};

export const TICKET_STATUS_META: Record<SupportStatus, { label: string; tone: 'orange' | 'green' | 'slate' }> = {
  OPEN: { label: 'Açıq', tone: 'orange' },
  ANSWERED: { label: 'Cavablandı', tone: 'green' },
  CLOSED: { label: 'Bağlandı', tone: 'slate' },
};

export const TICKET_CATEGORY_LABELS: Record<SupportTicket['category'], string> = {
  PAYMENT: 'Ödəniş',
  ACCOUNT: 'Hesab',
  CONTENT: 'Məzmun',
  BUG: 'Texniki xəta',
  GENERAL: 'Ümumi',
};

export const SOCIAL_POST_TYPE_LABELS: Record<SocialPostPreview['type'], string> = {
  DAILY_QUESTION: 'Günün sualı',
  STREAK_MILESTONE: 'Seriya mərhələsi',
  WEEKLY_XP: 'Həftəlik XP',
  DAILY_XP: 'Gündəlik XP',
  PERFECT_QUIZ: 'Qüsursuz nəticə',
  LEAGUE_PROMOTION: 'Liqa yüksəlişi',
  MEDAL_EARNED: 'Yeni medal',
};

export const FRAUD_SEVERITY_META: Record<FraudSignal['severity'], { label: string; tone: 'red' | 'orange' | 'slate' }> = {
  HIGH: { label: 'Yüksək', tone: 'red' },
  MEDIUM: { label: 'Orta', tone: 'orange' },
  LOW: { label: 'Aşağı', tone: 'slate' },
};

export const FRAUD_STATUS_META: Record<FraudSignal['status'], { label: string; tone: 'orange' | 'purple' | 'green' }> = {
  OPEN: { label: 'Açıq', tone: 'orange' },
  SHADOW_FLAGGED: { label: 'Shadow-flag', tone: 'purple' },
  CLEARED: { label: 'Təmizlənib', tone: 'green' },
};

export const FRAUD_TYPE_LABELS: Record<FraudSignal['type'], string> = {
  RAPID_CORRECT_ANSWERS: 'Sürətli düzgün cavablar',
  REFERRAL_SAME_DEVICE: 'Eyni cihazdan dəvət',
  AD_REPLAY_ATTEMPT: 'Reklam təkrar cəhdi',
  SESSION_ABUSE: 'Sessiya sui-istifadəsi',
};

export const SUBJECT_VISUAL_MAP: Record<
  SubjectAccentKey,
  { color: string; shadow: string; softLight: string; softDark: string; icon: string; label: string }
> = {
  logic: {
    color: '#0EA5E9',
    shadow: '#0369A1',
    softLight: '#E0F2FE',
    softDark: '#112C44',
    icon: '/assets/icons/subject_logic.svg',
    label: 'Məntiq',
  },
  informatics: {
    color: '#7C3AED',
    shadow: '#5B21B6',
    softLight: '#F3E8FF',
    softDark: '#2B1B4D',
    icon: '/assets/icons/subject_informatics.svg',
    label: 'İnformatika',
  },
  azerbaijani: {
    color: '#F97316',
    shadow: '#C2410C',
    softLight: '#FFEDD5',
    softDark: '#3A2212',
    icon: '/assets/icons/subject_azerbaijani.svg',
    label: 'Azərbaycan dili',
  },
  english: {
    color: '#EC4899',
    shadow: '#BE185D',
    softLight: '#FCE7F3',
    softDark: '#3D172E',
    icon: '/assets/icons/subject_english.svg',
    label: 'Xarici dil',
  },
  general: {
    color: '#FFBE32',
    shadow: '#D39410',
    softLight: '#FFF6DC',
    softDark: '#332A14',
    icon: '/assets/icons/subject_general.svg',
    label: 'Ümumi',
  },
};

// Exact 3-layer metallic trophy palette from lib/features/leaderboard/league_header.dart
export const LEAGUES: {
  tier: LeagueTier;
  label: string;
  minXp: number;
  shadow: string;
  face: string;
  light: string;
  color: string;
  bg: string;
}[] = [
  { tier: 'BRONZE', label: 'Bürünc', minXp: 0, shadow: '#BE591B', face: '#FF8D22', light: '#FFD18E', color: '#BE591B', bg: '#FDF0E4' },
  { tier: 'SILVER', label: 'Gümüş', minXp: 250, shadow: '#69849B', face: '#AAC6DD', light: '#E6F7FF', color: '#4B657B', bg: '#EEF2F6' },
  { tier: 'GOLD', label: 'Qızıl', minXp: 500, shadow: '#D39410', face: '#FFBE32', light: '#FFE4A0', color: '#A66F00', bg: '#FEF3C7' },
  { tier: 'EMERALD', label: 'Zümrüd', minXp: 750, shadow: '#096B6B', face: '#20B6A5', light: '#94F2D9', color: '#096B6B', bg: '#D1FAE5' },
  { tier: 'DIAMOND', label: 'Almaz', minXp: 1000, shadow: '#2876CA', face: '#35C3EE', light: '#9BFAFF', color: '#1A5FA8', bg: '#E0F2FE' },
  { tier: 'RUBY', label: 'Yaqut', minXp: 1250, shadow: '#AD3046', face: '#FF6170', light: '#FFBAC2', color: '#AD3046', bg: '#FEE2E2' },
  { tier: 'SAPPHIRE', label: 'Safir', minXp: 1500, shadow: '#354CB3', face: '#668FFF', light: '#BCCFFF', color: '#2B3E96', bg: '#DBEAFE' },
  { tier: 'AMETHYST', label: 'Ametist', minXp: 1750, shadow: '#8147AE', face: '#C48AF8', light: '#F0CFFF', color: '#6E3899', bg: '#F3E8FF' },
  { tier: 'OBSIDIAN', label: 'Obsidian', minXp: 2000, shadow: '#323151', face: '#69688E', light: '#BFBDDC', color: '#323151', bg: '#E2E8F0' },
  { tier: 'IZI', label: 'İzi', minXp: 2500, shadow: '#CC5712', face: '#FF8D22', light: '#FFDE78', color: '#CC5712', bg: '#FFF0DF' },
];

export const BANNER_DEEPLINK_WHITELIST: { value: BannerDeepLink; label: string }[] = [
  { value: 'store', label: 'Mağaza (store)' },
  { value: 'mock-exam', label: 'Sınaqlar (mock-exam)' },
  { value: 'subjects', label: 'Fənlər (subjects)' },
  { value: 'subscription', label: 'İzi Plus (subscription)' },
  { value: 'promo', label: 'Promo kod (promo)' },
  { value: 'mistakes', label: 'Səhv arxivi (mistakes)' },
  { value: 'stats', label: 'Statistika (stats)' },
  { value: 'saved', label: 'Saxlanılanlar (saved)' },
  { value: 'achievements', label: 'Nailiyyətlər (achievements)' },
  { value: 'referral', label: 'Dost dəvəti (referral)' },
  { value: 'leaderboard', label: 'Reytinq (leaderboard)' },
  { value: 'profile', label: 'Profil (profile)' },
];

export const TX_REASON_LABELS: Record<string, { label: string; category: 'EARN' | 'SPEND' | 'ADMIN' }> = {
  IAP_PURCHASE: { label: 'Almaz paketi (IAP)', category: 'EARN' },
  AD_REWARD: { label: 'Reklam izləmə (SSV)', category: 'EARN' },
  REFERRAL: { label: 'Dost dəvəti bonusu', category: 'EARN' },
  DAILY_CHEST: { label: 'Gündəlik sandıq', category: 'EARN' },
  GOAL_CHEST: { label: 'Gündəlik hədəf sandığı', category: 'EARN' },
  TOPIC_CHEST: { label: 'Mövzu sandığı', category: 'EARN' },
  SHOP_FREEZE: { label: 'Seriya qoruması', category: 'SPEND' },
  SHOP_XP_BOOST: { label: '2× XP Boost (15 dəq)', category: 'SPEND' },
  SHOP_HINT: { label: 'İpucu paketi', category: 'SPEND' },
  STREAK_REPAIR: { label: 'Seriyanı bərpa et', category: 'SPEND' },
  ENERGY_REFILL: { label: 'Tam enerji (25)', category: 'SPEND' },
  EXAM_PURCHASE: { label: 'Sınaq alışı', category: 'SPEND' },
  CUSTOM_PRACTICE: { label: 'Fərdi məşq (20 sual)', category: 'SPEND' },
  ADMIN_ADJUST: { label: 'Admin düzəlişi', category: 'ADMIN' },
  REFUND: { label: 'Geri ödəniş (Refund)', category: 'ADMIN' },
};

/** Exact 30 achievements from `lib/features/achievements/achievement_definitions.dart`. */
export const ACHIEVEMENTS_SUMMARY: {
  id: string;
  title: string;
  unit: string;
  tiers: string;
  scope: string;
  icon: string;
  primary: string;
  shadow: string;
  shape: BadgeFrameShape;
}[] = [
  { id: 'quizExplorer', title: 'İlk test', unit: 'test', tiers: '1 / 5 / 10', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_quiz.svg', primary: '#138C8C', shadow: '#096B6B', shape: 'shield' },
  { id: 'perfectionist', title: 'Qüsursuz zəka', unit: 'qüsursuz test', tiers: '1 / 3 / 6', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_perfect.svg', primary: '#1CB0F6', shadow: '#0369A1', shape: 'hexagon' },
  { id: 'starCollector', title: 'Ulduz ovçusu', unit: 'ulduz', tiers: '6 / 15 / 25', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_stars.svg', primary: '#FFBE32', shadow: '#D39410', shape: 'rosette' },
  { id: 'topicConqueror', title: 'Mövzu fatehi', unit: 'mövzu', tiers: '1 / 4 / 9', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_topics.svg', primary: '#58CC02', shadow: '#46A302', shape: 'shield' },
  { id: 'streakKeeper', title: 'Alov qoruyucusu', unit: 'gün', tiers: '3 / 7 / 30', scope: 'Seriya', icon: '/assets/icons/streak_flame.svg', primary: '#FF76A3', shadow: '#BE164F', shape: 'medallion' },
  { id: 'leagueClimber', title: 'Zəfər yolu', unit: 'XP', tiers: '250 / 1000 / 2500', scope: 'Liqa', icon: '/assets/icons/achievements/ach_league.svg', primary: '#7C3AED', shadow: '#5B21B6', shape: 'hexagon' },
  { id: 'dailyDisciplined', title: 'Hədəf çempionu', unit: 'gün', tiers: '1 / 5 / 14', scope: 'Gündəlik', icon: '/assets/icons/achievements/ach_goal.svg', primary: '#EC4899', shadow: '#BE185D', shape: 'medallion' },
  { id: 'mistakeFixer', title: 'Səhv düzəldən', unit: 'düzəliş', tiers: '1 / 5 / 15', scope: 'Təkrar', icon: '/assets/icons/achievements/ach_fix.svg', primary: '#0D9488', shadow: '#115E59', shape: 'shield' },
  { id: 'chestHunter', title: 'Xəzinə ovçusu', unit: 'sandıq', tiers: '1 / 4 / 10', scope: 'Mükafat', icon: '/assets/icons/achievements/ach_chest.svg', primary: '#F59E0B', shadow: '#B45309', shape: 'rosette' },
  { id: 'answered', title: 'Sual marafonu', unit: 'sual', tiers: '20 / 50 / 100', scope: '1 Gün', icon: '/assets/icons/achievements/ach_answered.svg', primary: '#026FBB', shadow: '#08336A', shape: 'shield' },
  { id: 'correct', title: 'Dəqiq atış', unit: 'düzgün cavab', tiers: '15 / 40 / 80', scope: '1 Gün', icon: '/assets/icons/achievements/ach_correct.svg', primary: '#009779', shadow: '#064842', shape: 'rosette' },
  { id: 'goalRun', title: 'Hədəf seriyası', unit: 'gün', tiers: '2 / 5 / 10', scope: 'Ardıcıl', icon: '/assets/icons/achievements/ach_goalRun.svg', primary: '#AC428F', shadow: '#551B50', shape: 'medallion' },
  { id: 'topics', title: 'Xəritəçi', unit: 'mövzu', tiers: '2 / 3 / 5', scope: '1 Gün', icon: '/assets/icons/achievements/ach_topics.svg', primary: '#118B9D', shadow: '#073F57', shape: 'hexagon' },
  { id: 'variety', title: 'Yeni yollar', unit: 'test', tiers: '3 / 6 / 10', scope: '1 Gün', icon: '/assets/icons/achievements/ach_variety.svg', primary: '#6455DB', shadow: '#32247D', shape: 'shield' },
  { id: 'triple', title: 'Ulduz yağışı', unit: 'test', tiers: '2 / 5 / 9', scope: '1 Gün', icon: '/assets/icons/achievements/ach_triple.svg', primary: '#D36A08', shadow: '#673109', shape: 'rosette' },
  { id: 'flawless', title: 'Səhvsiz seriya', unit: 'test', tiers: '2 / 4 / 7', scope: '1 Gün', icon: '/assets/icons/achievements/ach_flawless.svg', primary: '#D33F56', shadow: '#691D36', shape: 'medallion' },
  { id: 'mastery', title: 'Almaz kolleksiyası', unit: 'test', tiers: '4 / 12 / 30', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_mastery.svg', primary: '#7251CA', shadow: '#39206E', shape: 'hexagon' },
  { id: 'comeback', title: 'İkinci nəfəs', unit: 'test', tiers: '2 / 6 / 15', scope: 'Təkrar', icon: '/assets/icons/achievements/ach_comeback.svg', primary: '#06A6BF', shadow: '#064D6C', shape: 'shield' },
  { id: 'days', title: 'Məşq təqvimi', unit: 'gün', tiers: '3 / 14 / 60', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_days.svg', primary: '#DA4778', shadow: '#701E45', shape: 'rosette' },
  { id: 'wisdom', title: 'Bilik xəzinəsi', unit: 'düzgün cavab', tiers: '50 / 250 / 1000', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_wisdom.svg', primary: '#338F3A', shadow: '#164D32', shape: 'medallion' },
  { id: 'doubleChest', title: 'Qoşa xəzinə', unit: 'gün', tiers: '2 / 7 / 21', scope: 'Sandıq', icon: '/assets/icons/achievements/ach_doubleChest.svg', primary: '#C57909', shadow: '#673508', shape: 'hexagon' },
  { id: 'weekCorrect', title: 'Zəka zirvəsi', unit: 'cavab', tiers: '35 / 100 / 250', scope: 'Həftə', icon: '/assets/icons/achievements/ach_weekCorrect.svg', primary: '#0E93BA', shadow: '#064268', shape: 'shield' },
  { id: 'weekStars', title: 'Süd yolu', unit: 'ulduz', tiers: '12 / 30 / 75', scope: 'Həftə', icon: '/assets/icons/achievements/ach_weekStars.svg', primary: '#7145CC', shadow: '#351D79', shape: 'rosette' },
  { id: 'weekPerfect', title: 'Qızıl qələm', unit: 'test', tiers: '3 / 8 / 20', scope: 'Həftə', icon: '/assets/icons/achievements/ach_weekPerfect.svg', primary: '#C35A19', shadow: '#722F16', shape: 'hexagon' },
  { id: 'weekDays', title: 'Yeddi gün', unit: 'gün', tiers: '3 / 5 / 7', scope: 'Həftə', icon: '/assets/icons/achievements/ach_weekDays.svg', primary: '#109B70', shadow: '#06503D', shape: 'medallion' },
  { id: 'weekTopics', title: 'Bilik körpüsü', unit: 'mövzu', tiers: '3 / 6 / 10', scope: 'Həftə', icon: '/assets/icons/achievements/ach_weekTopics.svg', primary: '#2777D4', shadow: '#113675', shape: 'shield' },
  { id: 'weekImproved', title: 'Yüksələn xətt', unit: 'test', tiers: '2 / 5 / 10', scope: 'Həftə', icon: '/assets/icons/achievements/ach_weekImproved.svg', primary: '#C53877', shadow: '#681542', shape: 'rosette' },
  { id: 'recoveries', title: 'Geri dönüş', unit: 'uğurlu təkrar', tiers: '2 / 6 / 15', scope: 'Həftə', icon: '/assets/icons/achievements/ach_recoveries.svg', primary: '#DB4C36', shadow: '#702820', shape: 'hexagon' },
  { id: 'steadyWeeks', title: 'Sabit addımlar', unit: 'həftə', tiers: '2 / 5 / 12', scope: 'Həftə', icon: '/assets/icons/achievements/ach_steadyWeeks.svg', primary: '#0B8B9E', shadow: '#134161', shape: 'medallion' },
  { id: 'strongDays', title: 'Onluqlar klubu', unit: 'gün', tiers: '3 / 10 / 30', scope: 'Ümumi', icon: '/assets/icons/achievements/ach_strongDays.svg', primary: '#944BCF', shadow: '#461C6F', shape: 'shield' },
];

/** Exact 18 personal records (12 daily/overall + 6 weekly) from `lib/features/profile/personal_records.dart`. */
export const PERSONAL_RECORDS_SUMMARY: {
  id: string;
  title: string;
  scope: 'Gündəlik / Ümumi' | 'Həftəlik';
  bg: string;
  color: string;
  icon: string;
  rule: string;
}[] = [
  { id: 'streak', title: 'Ən uzun seriya', scope: 'Gündəlik / Ümumi', bg: '#3D1516', color: '#FFA52E', icon: '/assets/icons/achievements/record_streak.svg', rule: 'Ardıcıl məşq günləri (təmir + dondurma daxil)' },
  { id: 'xp', title: 'Gündəlik XP', scope: 'Gündəlik / Ümumi', bg: '#382004', color: '#FFD32E', icon: '/assets/icons/achievements/record_xp.svg', rule: 'Bir gündə qazanılan ən çox XP (API rejimində Ümumi XP)' },
  { id: 'perfect', title: 'Qüsursuz testlər', scope: 'Gündəlik / Ümumi', bg: '#07372E', color: '#88F862', icon: '/assets/icons/achievements/record_perfect.svg', rule: 'Bir gündə 100% nəticə ilə bitirilən testlər' },
  { id: 'passed', title: 'Keçilən testlər', scope: 'Gündəlik / Ümumi', bg: '#102B4B', color: '#6CEAFF', icon: '/assets/icons/achievements/record_passed.svg', rule: 'Bir gündə ≥1★ ilə keçilən test sayı' },
  { id: 'stars', title: 'Gündəlik ulduzlar', scope: 'Gündəlik / Ümumi', bg: '#301746', color: '#EAB5FF', icon: '/assets/icons/achievements/record_stars.svg', rule: 'Bir gündə toplanan maksimum ulduz' },
  { id: 'answered', title: 'Günün sualları', scope: 'Gündəlik / Ümumi', bg: '#08336A', color: '#81EAFF', icon: '/assets/icons/achievements/record_answered.svg', rule: 'Bir gündə cavablanan sual sayı (boşlar sayılmır)' },
  { id: 'correct', title: 'Düzgün cavablar', scope: 'Gündəlik / Ümumi', bg: '#064842', color: '#76FFCF', icon: '/assets/icons/achievements/record_correct.svg', rule: 'Bir gündə düzgün cavablanan sual sayı' },
  { id: 'single', title: 'Bir testdə ən çox doğru', scope: 'Gündəlik / Ümumi', bg: '#551B50', color: '#FFB3E5', icon: '/assets/icons/achievements/record_single.svg', rule: 'Tək test cəhdində maksimum düzgün cavab' },
  { id: 'topics', title: 'Fərqli mövzular', scope: 'Gündəlik / Ümumi', bg: '#073F57', color: '#8EFFF7', icon: '/assets/icons/achievements/record_topics.svg', rule: 'Bir gündə məşq edilən fərqli mövzu sayı' },
  { id: 'variety', title: 'Fərqli testlər', scope: 'Gündəlik / Ümumi', bg: '#32247D', color: '#C3BCFF', icon: '/assets/icons/achievements/record_variety.svg', rule: 'Bir gündə keçilən unikal test sayı' },
  { id: 'triple', title: 'Üçulduzlu testlər', scope: 'Gündəlik / Ümumi', bg: '#673109', color: '#FFE586', icon: '/assets/icons/achievements/record_triple.svg', rule: 'Bir gündə 3★ (≥90%) qazanılan test sayı' },
  { id: 'flawless', title: 'Səhvsiz test seriyası', scope: 'Gündəlik / Ümumi', bg: '#691D36', color: '#FFAFB6', icon: '/assets/icons/achievements/record_flawless.svg', rule: 'Bir gündə ardıcıl 100% bitirilən test sayı' },
  { id: 'weekCorrect', title: 'Həftənin cavabları', scope: 'Həftəlik', bg: '#064268', color: '#86F6FF', icon: '/assets/icons/achievements/record_weekCorrect.svg', rule: 'Bazar ertəsi – Bazar: düzgün cavablar' },
  { id: 'weekStars', title: 'Həftənin ulduzları', scope: 'Həftəlik', bg: '#351D79', color: '#E1BCFF', icon: '/assets/icons/achievements/record_weekStars.svg', rule: 'Həftəlik toplanan maksimum ulduz' },
  { id: 'weekPerfect', title: 'Həftənin tam balları', scope: 'Həftəlik', bg: '#722F16', color: '#FFD574', icon: '/assets/icons/achievements/record_weekPerfect.svg', rule: 'Həftəlik 100% nəticəli testlər' },
  { id: 'weekDays', title: 'Aktiv günlər', scope: 'Həftəlik', bg: '#06503D', color: '#8DFFD6', icon: '/assets/icons/achievements/record_weekDays.svg', rule: 'Bir həftədə ən azı 1 sual həll edilən günlər' },
  { id: 'weekTopics', title: 'Mövzu müxtəlifliyi', scope: 'Həftəlik', bg: '#113675', color: '#A2DFFF', icon: '/assets/icons/achievements/record_weekTopics.svg', rule: 'Bir həftədə işlənən fərqli mövzular' },
  { id: 'weekImproved', title: 'Yaxşılaşan nəticələr', scope: 'Həftəlik', bg: '#681542', color: '#FFADD9', icon: '/assets/icons/achievements/record_weekImproved.svg', rule: 'Həftə ərzində ulduzu artan unikal testlər' },
];

// Exact accent, mascot image & reverse icon from lib/features/achievements/medals.dart & medal_art.dart
export const MEDALS_SUMMARY = [
  { id: 'start', title: 'İzi ilə ilk addım', rule: 'quizExplorer ≥ 1', rarity: 'Adi', accent: '#00B9B1', image: 'izi_map_wave', icon: '/assets/icons/node_book.svg' },
  { id: 'aim', title: 'Sərrast', rule: 'perfectionist ≥ 1', rarity: 'Adi', accent: '#7680FF', image: 'mascot_fox_celebrate', icon: '/assets/icons/izi_goal.svg' },
  { id: 'orbit', title: 'Ulduz ovçusu', rule: 'starCollector ≥ 15', rarity: 'Adi', accent: '#F69324', image: 'izi_map_star', icon: '/assets/icons/star_filled.svg' },
  { id: 'rhythm', title: 'Öz ritmində', rule: 'streakKeeper ≥ 3 və dailyDisciplined ≥ 2', rarity: 'Nadir', accent: '#FF586D', image: 'mascot_fox', icon: '/assets/icons/streak_flame.svg' },
  { id: 'reader', title: 'Kitab qurdu', rule: 'topicConqueror ≥ 3 və mastery ≥ 5', rarity: 'Nadir', accent: '#2AA3EA', image: 'izi_map_read', icon: '/assets/icons/hint_bulb.svg' },
  { id: 'retry', title: 'Əzmkarlıq', rule: 'mistakeFixer ≥ 10 və perfectionist ≥ 3', rarity: 'Nadir', accent: '#9B64EF', image: 'mascot_fox_study', icon: '/assets/icons/shield_verify.svg' },
  { id: 'sprint', title: 'Sürətli start', rule: 'correct ≥ 50', rarity: 'Nadir', accent: '#01B483', image: 'izi_map_star', icon: '/assets/icons/xp_bolt.svg' },
  { id: 'week', title: 'Yeddi zirvə', rule: 'goalRun ≥ 7', rarity: 'Epik', accent: '#FA6C31', image: 'izi_map_wave', icon: '/assets/icons/onboarding_goal_sun.svg' },
  { id: 'scholar', title: 'Bilik ustası', rule: 'wisdom ≥ 500 və topicConqueror ≥ 10', rarity: 'Epik', accent: '#406CDB', image: 'izi_map_read', icon: '/assets/icons/node_book.svg' },
  { id: 'galaxy', title: 'Ulduz dəstəsi', rule: 'starCollector ≥ 100 və perfectionist ≥ 10', rarity: 'Epik', accent: '#B24AD9', image: 'izi_map_star', icon: '/assets/icons/diamond.svg' },
  { id: 'marathon', title: 'Marafonçu', rule: 'streakKeeper ≥ 30 və dailyDisciplined ≥ 20', rarity: 'Əfsanəvi', accent: '#E74482', image: 'mascot_fox', icon: '/assets/icons/streak_flame.svg' },
  { id: 'legend', title: 'İzi əfsanəsi', rule: 'topicConqueror ≥ 20, mastery ≥ 50, wisdom ≥ 1000', rarity: 'Əfsanəvi', accent: '#254181', image: 'mascot_fox_celebrate', icon: '/assets/icons/crown.svg' },
];

export const API_CONTRACT_ENDPOINTS: ApiContractEndpoint[] = [
  { module: 'İcmal', method: 'GET', greenfieldPath: '/admin/v1/dashboard', legacySwaggerPath: '/api/v1/admin/dashboard', status: 'EXTEND_LEGACY', notes: 'DİM hazırlıq barı, almaz dövriyyəsi, ledger sağlamlığı əlavə olunmalıdır' },
  { module: 'Kataloq', method: 'GET', greenfieldPath: '/admin/v1/catalog/tracks', legacySwaggerPath: '/api/v1/admin/catalog/tracks', status: 'READY_IN_SPEC', notes: 'İstiqamət, fənn, mövzu və adi dərs (topic.quizzes) idarəsi' },
  { module: 'Kataloq', method: 'POST', greenfieldPath: '/admin/v1/catalog/tracks', status: 'NEW_GREENFIELD', notes: 'Yeni imtahan istiqaməti yaratma (PATCH/DELETE :id dəstəyi ilə)' },
  { module: 'Kataloq', method: 'POST', greenfieldPath: '/admin/v1/catalog/subjects', status: 'NEW_GREENFIELD', notes: 'İstiqamətə yeni fənn əlavə etmə (PATCH/DELETE :id dəstəyi ilə)' },
  { module: 'Kataloq', method: 'PATCH', greenfieldPath: '/admin/v1/catalog/topics/:id/published', legacySwaggerPath: '/api/v1/admin/catalog/topics/{topicId}/published', status: 'EXTEND_LEGACY', notes: 'Publish validation: placeholder başlıqlar bloklanmalıdır; silmə və sıralama (reorder)' },
  { module: 'Kataloq', method: 'DELETE', greenfieldPath: '/admin/v1/catalog/topics/:id/quizzes/:quizId', status: 'NEW_GREENFIELD', notes: 'Mövzu daxilindəki dərsi silmə və yenidən nömrələmə' },
  { module: 'Sual Bankı', method: 'POST', greenfieldPath: '/admin/v1/questions', legacySwaggerPath: '/api/v1/admin/questions', status: 'EXTEND_LEGACY', notes: 'OPEN_ENDED, LISTENING (audioUrl), imageUrl, ESSAY (rubric JSONB), poolTag dəstəyi' },
  { module: 'Sual Bankı', method: 'POST', greenfieldPath: '/admin/v1/questions/import', legacySwaggerPath: '/api/v1/admin/questions/import', status: 'READY_IN_SPEC', notes: 'Sandboxed CSV/XLSX parser + formula injection qoruması' },
  { module: 'Sınaqlar', method: 'GET', greenfieldPath: '/admin/v1/exams/products', legacySwaggerPath: '/api/v1/admin/catalog/general-mocks', status: 'NEW_GREENFIELD', notes: 'DIAGNOSTIC, CUSTOM_PRACTICE, TOPIC_MOCK, TOPIC_BUNDLE_3, GENERAL_MOCK (DELETE :id dəstəyi ilə)' },
  { module: 'Esse Yoxlanışı', method: 'GET', greenfieldPath: '/admin/v1/essays/review-queue', status: 'NEW_GREENFIELD', notes: 'Anonimləşdirilmiş esse növbəsi, 0–5 bal rubrikası, ESSAY_REVIEWED push' },
  { module: 'Şikayətlər', method: 'GET', greenfieldPath: '/admin/v1/reports/questions', legacySwaggerPath: '/api/v1/admin/questions/reports', status: 'EXTEND_LEGACY', notes: 'Mobildən gələn question_reports (5 səbəb) idarəsi və suala birbaşa keçid' },
  { module: 'Dəstək', method: 'POST', greenfieldPath: '/admin/v1/support/messages/:id/answer', legacySwaggerPath: '/api/v1/admin/support/messages/{id}/answer', status: 'READY_IN_SPEC', notes: 'Cavablama, bağlama, FAQ və hüquqi sənədlər (mobil: TERMS, PRIVACY)' },
  { module: 'FAQ & Hüquqi', method: 'PUT', greenfieldPath: '/admin/v1/legal/:type', legacySwaggerPath: '/api/v1/public/support/legal/{type}', status: 'NEW_GREENFIELD', notes: 'Mobil tətbiq böyük hərflə TERMS / PRIVACY çağırır (LICENSE lokal Flutter-dədir)' },
  { module: 'İstifadəçilər', method: 'GET', greenfieldPath: '/admin/v1/users', legacySwaggerPath: '/api/v1/admin/users', status: 'EXTEND_LEGACY', notes: 'displayName = Ad Soyad (mobil UserProfile.fullName!), 13-parametrli avatar JSONB, enerji, almaz, liqa, shadowFlag' },
  { module: 'İstifadəçilər', method: 'POST', greenfieldPath: '/admin/v1/users/:id/xp', status: 'NEW_GREENFIELD', notes: 'Auditli XP korreksiyası + total XP əsasında liqa yenilənməsi' },
  { module: 'İstifadəçilər', method: 'POST', greenfieldPath: '/admin/v1/users/:id/entitlements', status: 'NEW_GREENFIELD', notes: 'Manual abunəlik / sınaq variantı / dəst hədiyyəsi' },
  { module: 'İstifadəçilər', method: 'POST', greenfieldPath: '/admin/v1/users/:id/block', legacySwaggerPath: '/api/v1/admin/users/{userId}/block', status: 'READY_IN_SPEC', notes: 'Blok/blokdan çıxarma + aktiv sessiyaları ləğv etmə' },
  { module: 'İqtisadiyyat', method: 'POST', greenfieldPath: '/admin/v1/ledger/adjust', legacySwaggerPath: '/api/v1/admin/coins/adjust', status: 'EXTEND_LEGACY', notes: 'Legacy /billing/coins əvəzinə double-entry diamond_ledger + two-person approval + Idempotency-Key' },
  { module: 'İqtisadiyyat', method: 'GET', greenfieldPath: '/admin/v1/shop/items', status: 'NEW_GREENFIELD', notes: 'STREAK_FREEZE (30), XP_BOOST (25), HINT (10), STREAK_REPAIR (20), ENERGY_REFILL (60), EXTRA_TIME (Tezliklə)' },
  { module: 'İqtisadiyyat', method: 'PUT', greenfieldPath: '/admin/v1/economy/settings', status: 'NEW_GREENFIELD', notes: 'Asia/Baku limitləri (enerji=25, comboBonus=6, sandıq=10/10/25, reklam=5×3)' },
  { module: 'İqtisadiyyat', method: 'GET', greenfieldPath: '/admin/v1/reconciliation', status: 'NEW_GREENFIELD', notes: 'Gecəlik SUM(ledger.delta) == diamond_wallets.balance yoxlaması' },
  { module: 'İqtisadiyyat', method: 'POST', greenfieldPath: '/admin/v1/promo-codes', legacySwaggerPath: '/api/v1/admin/billing/promo-codes', status: 'READY_IN_SPEC', notes: 'Almaz, XP boost, İzi Plus günləri və endirim kodları' },
  { module: 'Sosial', method: 'GET', greenfieldPath: '/admin/v1/social/posts', status: 'NEW_GREENFIELD', notes: 'Lent postlarının moderasiyası (gizlət / bərpa et)' },
  { module: 'Bannerlər', method: 'POST', greenfieldPath: '/admin/v1/banners', legacySwaggerPath: '/api/v1/admin/mobile/banners', status: 'EXTEND_LEGACY', notes: 'linkType: IN_APP|EXTERNAL və strict deepLink whitelist' },
  { module: 'Kampaniyalar', method: 'POST', greenfieldPath: '/admin/v1/campaigns/:key/run', legacySwaggerPath: '/api/v1/admin/notifications/campaigns/{campaign}/run', status: 'READY_IN_SPEC', notes: 'Asia/Baku scheduler (default xatırlatma 20:00), hazirol_push_v2 / daily_study_v2 kanalları' },
  { module: 'Audit & Fraud', method: 'GET', greenfieldPath: '/admin/v1/audit-log', status: 'NEW_GREENFIELD', notes: 'Dəyişməz admin_audit_log + MFA + RBAC + fraud_signals' },
  { module: 'Anti-Cheat', method: 'PATCH', greenfieldPath: '/admin/v1/fraud-signals/:id', status: 'NEW_GREENFIELD', notes: 'Shadow-flag / təmizləmə qərarı + leaderboard təcridi' },
];

export const PLACEHOLDER_TITLE_PATTERN = /^(test|demo|sample|todo|abc|asdf|qwerty|yeni\s*test|\d+)[\s_\-\d]*$/i;

export function isPlaceholderTitle(text: string): boolean {
  const trimmed = text.trim();
  if (trimmed.length < 3) return true;
  return PLACEHOLDER_TITLE_PATTERN.test(trimmed);
}
