import React, { useMemo, useState } from 'react';
import {
  Plus,
  CheckCircle2,
  Clock,
  Gift,
  AlertCircle,
  BookOpen,
  Pencil,
  Trash2,
  ArrowUp,
  ArrowDown,
} from 'lucide-react';
import { DuoCard, Badge, DuoSwitch, SubjectBadgeIcon, Modal, ProgressBar, EmptyState } from '../components/ui/Primitives';
import { IziMascotBanner, IziPathNode } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import { isPlaceholderTitle, onAccent, SUBJECT_VISUAL_MAP } from '../data/constants';
import type { AdminStoreState, LessonQuiz, Subject, SubjectAccentKey, Topic, Track } from '../types/admin';

const ACCENT_OPTIONS: SubjectAccentKey[] = ['logic', 'informatics', 'azerbaijani', 'english', 'general'];

function toCodeSlug(input: string, fallback: string): string {
  const map: Record<string, string> = {
    ə: 'e',
    Ə: 'E',
    ş: 's',
    Ş: 'S',
    ç: 'c',
    Ç: 'C',
    ğ: 'g',
    Ğ: 'G',
    ö: 'o',
    Ö: 'O',
    ü: 'u',
    Ü: 'U',
    ı: 'i',
    İ: 'I',
  };
  const replaced = input
    .split('')
    .map((ch) => map[ch] ?? ch)
    .join('')
    .toUpperCase()
    .replace(/[^A-Z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '');
  return replaced || fallback;
}

type DeleteTarget =
  | { kind: 'track'; id: string; title: string; detail: string }
  | { kind: 'subject'; id: string; title: string; detail: string }
  | { kind: 'topic'; id: string; title: string; detail: string }
  | { kind: 'quiz'; topicId: string; id: string; title: string; detail: string };

interface CatalogViewProps {
  state: AdminStoreState;
  onCreateTrack: (input: Omit<Track, 'id' | 'subjectsCount' | 'learnersCount' | 'comingSoon'>) => Promise<void>;
  onUpdateTrack: (trackId: string, patch: Pick<Track, 'name' | 'subtitle' | 'code' | 'accentKey' | 'iconKey'>) => Promise<void>;
  onDeleteTrack: (trackId: string) => Promise<void>;
  onToggleTrack: (trackId: string, published: boolean) => Promise<void>;
  onCreateSubject: (input: Omit<Subject, 'id' | 'topicsCount' | 'publishedQuestions'>) => Promise<void>;
  onUpdateSubject: (subjectId: string, patch: Pick<Subject, 'name' | 'code' | 'description' | 'accentKey' | 'iconKey' | 'targetDimQuestions'>) => Promise<void>;
  onDeleteSubject: (subjectId: string) => Promise<void>;
  onToggleSubject: (subjectId: string, published: boolean) => Promise<void>;
  onToggleTopic: (topicId: string, published: boolean) => Promise<void>;
  onToggleQuiz: (topicId: string, quizId: string, published: boolean) => Promise<void>;
  onCreateTopic: (input: Omit<Topic, 'id' | 'quizzes' | 'mockVariantsCount' | 'publishedQuestions'>) => Promise<void>;
  onUpdateTopic: (topicId: string, patch: Pick<Topic, 'title' | 'subtitle' | 'hasTopicChest'>) => Promise<void>;
  onDeleteTopic: (topicId: string) => Promise<void>;
  onMoveTopic: (topicId: string, direction: 'up' | 'down') => Promise<void>;
  onCreateQuiz: (topicId: string, input: Omit<LessonQuiz, 'id' | 'topicId' | 'averageScorePct'>) => Promise<void>;
  onUpdateQuiz: (topicId: string, quizId: string, patch: Pick<LessonQuiz, 'title' | 'estimatedMinutes' | 'questionCount' | 'passThresholdPct'>) => Promise<void>;
  onDeleteQuiz: (topicId: string, quizId: string) => Promise<void>;
  onOpenQuestionsForTopic: (topicId: string) => void;
}

export const CatalogView: React.FC<CatalogViewProps> = ({
  state,
  onCreateTrack,
  onUpdateTrack,
  onDeleteTrack,
  onToggleTrack,
  onCreateSubject,
  onUpdateSubject,
  onDeleteSubject,
  onToggleSubject,
  onToggleTopic,
  onToggleQuiz,
  onCreateTopic,
  onUpdateTopic,
  onDeleteTopic,
  onMoveTopic,
  onCreateQuiz,
  onUpdateQuiz,
  onDeleteQuiz,
  onOpenQuestionsForTopic,
}) => {
  const [activeTrackId, setActiveTrackId] = useState(state.tracks[0]?.id ?? 'track_mag');
  const [activeSubjectId, setActiveSubjectId] = useState<string>(state.subjects[0]?.id ?? 'sub_logic');

  // Track modal state
  const [trackModalOpen, setTrackModalOpen] = useState(false);
  const [editingTrack, setEditingTrack] = useState<Track | null>(null);
  const [trackName, setTrackName] = useState('');
  const [trackCode, setTrackCode] = useState('');
  const [trackSubtitle, setTrackSubtitle] = useState('');
  const [trackAccent, setTrackAccent] = useState<SubjectAccentKey>('general');
  const [trackPublished, setTrackPublished] = useState(false);

  // Subject modal state
  const [subjectModalOpen, setSubjectModalOpen] = useState(false);
  const [editingSubject, setEditingSubject] = useState<Subject | null>(null);
  const [subName, setSubName] = useState('');
  const [subCode, setSubCode] = useState('');
  const [subDescription, setSubDescription] = useState('');
  const [subAccent, setSubAccent] = useState<SubjectAccentKey>('logic');
  const [subTargetQuestions, setSubTargetQuestions] = useState(100);
  const [subPublished, setSubPublished] = useState(true);

  // Topic modal state
  const [topicModalOpen, setTopicModalOpen] = useState(false);
  const [editingTopic, setEditingTopic] = useState<Topic | null>(null);
  const [topicTitle, setTopicTitle] = useState('');
  const [topicSubtitle, setTopicSubtitle] = useState('');
  const [topicChest, setTopicChest] = useState(false);

  // Quiz modal state
  const [quizModalTopic, setQuizModalTopic] = useState<Topic | null>(null);
  const [editingQuiz, setEditingQuiz] = useState<LessonQuiz | null>(null);
  const [quizTitle, setQuizTitle] = useState('');
  const [quizMinutes, setQuizMinutes] = useState(6);
  const [quizQuestions, setQuizQuestions] = useState(5);
  const [quizPassPct, setQuizPassPct] = useState(50);

  // Delete confirmation modal state
  const [deleteTarget, setDeleteTarget] = useState<DeleteTarget | null>(null);

  const activeTrack = useMemo(
    () => state.tracks.find((t) => t.id === activeTrackId) ?? state.tracks[0],
    [state.tracks, activeTrackId],
  );

  const trackSubjects = useMemo(
    () => (activeTrack ? state.subjects.filter((s) => s.trackId === activeTrack.id).sort((a, b) => a.ordinal - b.ordinal) : []),
    [state.subjects, activeTrack],
  );

  const selectedSubject: Subject | undefined =
    trackSubjects.find((s) => s.id === activeSubjectId) ?? trackSubjects[0];

  const subjectTopics = useMemo(
    () => (selectedSubject ? state.topics.filter((t) => t.subjectId === selectedSubject.id).sort((a, b) => a.ordinal - b.ordinal) : []),
    [state.topics, selectedSubject],
  );

  const trackNameInvalid = trackName.trim().length > 0 && isPlaceholderTitle(trackName);
  const subNameInvalid = subName.trim().length > 0 && isPlaceholderTitle(subName);
  const topicTitleInvalid = topicTitle.trim().length > 0 && isPlaceholderTitle(topicTitle);
  const quizTitleInvalid = quizTitle.trim().length > 0 && isPlaceholderTitle(quizTitle);

  // Track handlers
  const openNewTrack = () => {
    setEditingTrack(null);
    setTrackName('');
    setTrackCode('');
    setTrackSubtitle('');
    setTrackAccent('general');
    setTrackPublished(false);
    setTrackModalOpen(true);
  };

  const openEditTrack = (track: Track) => {
    setEditingTrack(track);
    setTrackName(track.name);
    setTrackCode(track.code);
    setTrackSubtitle(track.subtitle);
    setTrackAccent(track.accentKey);
    setTrackPublished(track.published);
    setTrackModalOpen(true);
  };

  const handleSaveTrack = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!trackName.trim() || trackNameInvalid) return;
    const code = toCodeSlug(trackCode.trim() || trackName.trim(), 'TRACK');
    if (editingTrack) {
      await onUpdateTrack(editingTrack.id, {
        name: trackName.trim(),
        code,
        subtitle: trackSubtitle.trim() || 'İmtahan hazırlıq istiqaməti',
        accentKey: trackAccent,
        iconKey: trackAccent,
      });
    } else {
      await onCreateTrack({
        name: trackName.trim(),
        code,
        subtitle: trackSubtitle.trim() || 'İmtahan hazırlıq istiqaməti',
        accentKey: trackAccent,
        iconKey: trackAccent,
        ordinal: state.tracks.length + 1,
        published: trackPublished,
      });
    }
    setTrackModalOpen(false);
    setEditingTrack(null);
  };

  // Subject handlers
  const openNewSubject = () => {
    setEditingSubject(null);
    setSubName('');
    setSubCode('');
    setSubDescription('');
    setSubAccent('logic');
    setSubTargetQuestions(100);
    setSubPublished(true);
    setSubjectModalOpen(true);
  };

  const openEditSubject = (sub: Subject) => {
    setEditingSubject(sub);
    setSubName(sub.name);
    setSubCode(sub.code);
    setSubDescription(sub.description);
    setSubAccent(sub.accentKey);
    setSubTargetQuestions(sub.targetDimQuestions);
    setSubPublished(sub.published);
    setSubjectModalOpen(true);
  };

  const handleSaveSubject = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!activeTrack || !subName.trim() || subNameInvalid) return;
    const code = toCodeSlug(subCode.trim() || subName.trim(), 'SUB');
    if (editingSubject) {
      await onUpdateSubject(editingSubject.id, {
        name: subName.trim(),
        code,
        description: subDescription.trim() || 'Addım-addım mövzular və gündəlik məşqlər',
        accentKey: subAccent,
        iconKey: subAccent,
        targetDimQuestions: Math.max(10, Number(subTargetQuestions) || 100),
      });
    } else {
      await onCreateSubject({
        trackId: activeTrack.id,
        name: subName.trim(),
        code,
        description: subDescription.trim() || 'Addım-addım mövzular və gündəlik məşqlər',
        accentKey: subAccent,
        iconKey: subAccent,
        ordinal: trackSubjects.length + 1,
        published: subPublished,
        targetDimQuestions: Math.max(10, Number(subTargetQuestions) || 100),
      });
    }
    setSubjectModalOpen(false);
    setEditingSubject(null);
  };

  // Topic handlers
  const openNewTopic = () => {
    setEditingTopic(null);
    setTopicTitle('');
    setTopicSubtitle('');
    setTopicChest(false);
    setTopicModalOpen(true);
  };

  const openEditTopic = (topic: Topic) => {
    setEditingTopic(topic);
    setTopicTitle(topic.title);
    setTopicSubtitle(topic.subtitle);
    setTopicChest(topic.hasTopicChest);
    setTopicModalOpen(true);
  };

  const handleSaveTopic = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedSubject || !topicTitle.trim() || topicTitleInvalid) return;
    if (editingTopic) {
      await onUpdateTopic(editingTopic.id, {
        title: topicTitle.trim(),
        subtitle: topicSubtitle.trim() || 'Addım-addım məşq və izahlar',
        hasTopicChest: topicChest,
      });
    } else {
      await onCreateTopic({
        subjectId: selectedSubject.id,
        title: topicTitle.trim(),
        subtitle: topicSubtitle.trim() || 'Addım-addım məşq və izahlar',
        ordinal: subjectTopics.length + 1,
        published: false,
        hasTopicChest: topicChest,
        topicChestDiamonds: 25,
      });
    }
    setEditingTopic(null);
    setTopicTitle('');
    setTopicSubtitle('');
    setTopicChest(false);
    setTopicModalOpen(false);
  };

  // Quiz handlers
  const openNewQuiz = (topic: Topic) => {
    setEditingQuiz(null);
    setQuizModalTopic(topic);
    setQuizTitle('');
    setQuizMinutes(5);
    setQuizQuestions(5);
    setQuizPassPct(50);
  };

  const openEditQuiz = (topic: Topic, quiz: LessonQuiz) => {
    setEditingQuiz(quiz);
    setQuizModalTopic(topic);
    setQuizTitle(quiz.title);
    setQuizMinutes(quiz.estimatedMinutes);
    setQuizQuestions(quiz.questionCount);
    setQuizPassPct(quiz.passThresholdPct);
  };

  const handleSaveQuiz = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!quizModalTopic || !quizTitle.trim() || quizTitleInvalid) return;
    if (editingQuiz) {
      await onUpdateQuiz(quizModalTopic.id, editingQuiz.id, {
        title: quizTitle.trim(),
        estimatedMinutes: quizMinutes,
        questionCount: quizQuestions,
        passThresholdPct: quizPassPct,
      });
    } else {
      await onCreateQuiz(quizModalTopic.id, {
        title: quizTitle.trim(),
        ordinal: quizModalTopic.quizzes.length + 1,
        estimatedMinutes: quizMinutes,
        questionCount: quizQuestions,
        published: false,
        passThresholdPct: quizPassPct,
      });
    }
    setEditingQuiz(null);
    setQuizTitle('');
    setQuizMinutes(5);
    setQuizQuestions(5);
    setQuizPassPct(50);
    setQuizModalTopic(null);
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    if (deleteTarget.kind === 'track') {
      await onDeleteTrack(deleteTarget.id);
    } else if (deleteTarget.kind === 'subject') {
      await onDeleteSubject(deleteTarget.id);
    } else if (deleteTarget.kind === 'topic') {
      await onDeleteTopic(deleteTarget.id);
    } else if (deleteTarget.kind === 'quiz') {
      await onDeleteQuiz(deleteTarget.topicId, deleteTarget.id);
    }
    setDeleteTarget(null);
  };

  const renderAccentPicker = (value: SubjectAccentKey, onChange: (key: SubjectAccentKey) => void) => (
    <div className="grid grid-cols-5 gap-2">
      {ACCENT_OPTIONS.map((key) => {
        const vis = SUBJECT_VISUAL_MAP[key];
        const selected = value === key;
        return (
          <button
            key={key}
            type="button"
            onClick={() => onChange(key)}
            className={`flex flex-col items-center gap-1.5 p-2 rounded-2xl border-2 cursor-pointer transition-all ${
              selected
                ? 'border-[var(--ink)] bg-[var(--bg-elevated)] scale-[1.03]'
                : 'border-[var(--border)] hover:border-[var(--border-strong)]'
            }`}
            title={vis.label}
          >
            <SubjectBadgeIcon accentKey={key} size={34} />
            <span className="text-[10px] font-bold text-[var(--muted)] truncate max-w-full">
              {vis.label.split(' ')[0]}
            </span>
          </button>
        );
      })}
    </div>
  );

  return (
    <div className="space-y-6 animate-view">
      {/* Mascot Header */}
      <IziMascotBanner
        mood="read"
        eyebrow="Öyrənmə Xəritəsi & Kataloq"
        title="İstiqamət, Fənn və Mövzu Yolu"
        subtitle="Mobil tətbiqdəki Duolingo-üslublu xəritə kimi: istiqamət, fənn, mövzu və adi dərsləri (topic.quizzes) tam idarə edə bilərsiniz."
        accentColor="#58CC02"
        accentShadow="#46A302"
        compact
      />

      {/* Tracks Selector */}
      <div>
        <div className="flex flex-wrap items-center justify-between gap-3 mb-3">
          <div>
            <h2 className="text-lg font-bold">İstiqamətlər (Tracks)</h2>
            <p className="text-xs text-[var(--muted)]">Aktiv və “Tezliklə” rejimində olan imtahan istiqamətləri</p>
          </div>
          <div className="flex items-center gap-2 flex-wrap">
            <Badge tone="gold">Qayda: Hər fənn öz xəritəsində</Badge>
            <TactileButton
              variant="primary"
              size="sm"
              icon={<Plus className="w-4 h-4" />}
              onClick={openNewTrack}
            >
              Yeni istiqamət
            </TactileButton>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
          {state.tracks.map((track) => {
            const active = activeTrack?.id === track.id;
            const liveSubCount = state.subjects.filter((s) => s.trackId === track.id).length;
            return (
              <DuoCard
                key={track.id}
                interactive
                onClick={() => setActiveTrackId(track.id)}
                className={`p-4 ${active ? 'border-[#FF8D22] ring-2 ring-[#FF8D22]/25' : ''}`}
              >
                <div className="flex items-start justify-between gap-2">
                  <SubjectBadgeIcon accentKey={track.accentKey} size={42} />
                  <div className="flex items-center gap-1" onClick={(e) => e.stopPropagation()}>
                    <button
                      type="button"
                      onClick={() => openEditTrack(track)}
                      aria-label={`${track.name} redaktə et`}
                      className="p-1.5 rounded-xl text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)] cursor-pointer transition-colors"
                    >
                      <Pencil className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() =>
                        setDeleteTarget({
                          kind: 'track',
                          id: track.id,
                          title: track.name,
                          detail: `Bu istiqamətə bağlı ${liveSubCount} fənn və bütün mövzu/suallar silinəcək.`,
                        })
                      }
                      aria-label={`${track.name} sil`}
                      className="p-1.5 rounded-xl text-[var(--muted)] hover:bg-[#FF4B4B]/12 hover:text-[#FF4B4B] cursor-pointer transition-colors"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                    <DuoSwitch
                      checked={track.published}
                      onChange={(v) => onToggleTrack(track.id, v)}
                      label={`${track.name} statusu`}
                    />
                  </div>
                </div>
                <div className="mt-3">
                  <div className="flex items-center gap-2 flex-wrap">
                    <span className="font-bold text-base">{track.name}</span>
                    {!track.published && <Badge tone="slate">Tezliklə</Badge>}
                  </div>
                  <p className="text-xs text-[var(--muted)] mt-1 line-clamp-2">{track.subtitle}</p>
                  <div className="mt-3 flex items-center justify-between text-xs font-bold text-[var(--muted)]">
                    <span>{liveSubCount} fənn</span>
                    <span>{track.learnersCount.toLocaleString()} tələbə</span>
                  </div>
                </div>
              </DuoCard>
            );
          })}
        </div>
      </div>

      {/* Subjects & Topics */}
      {!activeTrack ? (
        <EmptyState
          title="Hələ istiqamət yaradılmayıb"
          description="İlk imtahan istiqamətini əlavə edərək fənləri və mövzuları qura bilərsiniz."
          action={
            <TactileButton variant="primary" size="sm" icon={<Plus className="w-4 h-4" />} onClick={openNewTrack}>
              Yeni istiqamət
            </TactileButton>
          }
        />
      ) : trackSubjects.length === 0 ? (
        <DuoCard className="p-10 text-center flex flex-col items-center gap-3">
          <img src="/assets/images/izi_map_sleep.png" alt="İzi yatır" className="w-28 h-28 object-contain" />
          <div className="font-bold text-base">{activeTrack.name} istiqamətində hələ fənn yoxdur</div>
          <p className="text-xs text-[var(--muted)] max-w-sm">
            İlk fənni əlavə edərək bu istiqamət üçün öyrənmə xəritəsi və sual bankını qurmağa başlaya bilərsiniz.
          </p>
          <TactileButton
            variant="success"
            size="sm"
            icon={<Plus className="w-4 h-4" />}
            onClick={openNewSubject}
          >
            İlk fənni əlavə et
          </TactileButton>
        </DuoCard>
      ) : (
        <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
          {/* Left: Subject cards */}
          <div className="xl:col-span-4 space-y-3">
            <div className="flex items-center justify-between gap-2">
              <h3 className="text-sm font-bold uppercase tracking-wide text-[var(--muted)]">
                Fənlər ({trackSubjects.length})
              </h3>
              <button
                type="button"
                onClick={openNewSubject}
                className="text-xs font-bold text-[#3A8F00] dark:text-[#7CE82C] hover:underline inline-flex items-center gap-1 cursor-pointer"
              >
                <Plus className="w-3.5 h-3.5" /> Fənn əlavə et
              </button>
            </div>
            {trackSubjects.map((sub) => {
              const selected = selectedSubject?.id === sub.id;
              const vis = SUBJECT_VISUAL_MAP[sub.accentKey];
              const liveTopicsCount = state.topics.filter((t) => t.subjectId === sub.id).length;
              return (
                <DuoCard
                  key={sub.id}
                  interactive
                  onClick={() => setActiveSubjectId(sub.id)}
                  className={`p-4 ${selected ? 'border-2' : ''}`}
                  style={selected ? { borderColor: vis.color } : undefined}
                >
                  <div className="flex items-start justify-between gap-2">
                    <div className="flex items-center gap-3 min-w-0">
                      <SubjectBadgeIcon accentKey={sub.accentKey} size={40} />
                      <div className="min-w-0">
                        <div className="font-bold truncate">{sub.name}</div>
                        <div className="text-xs text-[var(--muted)]">
                          {liveTopicsCount} mövzu · {sub.publishedQuestions} sual
                        </div>
                      </div>
                    </div>
                    <div className="flex items-center gap-1 shrink-0" onClick={(e) => e.stopPropagation()}>
                      <button
                        type="button"
                        onClick={() => openEditSubject(sub)}
                        aria-label={`${sub.name} redaktə et`}
                        className="p-1.5 rounded-xl text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)] cursor-pointer transition-colors"
                      >
                        <Pencil className="w-3.5 h-3.5" />
                      </button>
                      <button
                        type="button"
                        onClick={() =>
                          setDeleteTarget({
                            kind: 'subject',
                            id: sub.id,
                            title: sub.name,
                            detail: `Bu fənnə bağlı ${liveTopicsCount} mövzu və ${sub.publishedQuestions} dərc olunmuş sual silinəcək.`,
                          })
                        }
                        aria-label={`${sub.name} sil`}
                        className="p-1.5 rounded-xl text-[var(--muted)] hover:bg-[#FF4B4B]/12 hover:text-[#FF4B4B] cursor-pointer transition-colors"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                      <DuoSwitch
                        checked={sub.published}
                        onChange={(v) => onToggleSubject(sub.id, v)}
                        label={`${sub.name} dərc statusu`}
                      />
                    </div>
                  </div>
                  <div className="mt-3 space-y-1">
                    <div className="flex justify-between text-[11px] font-bold text-[var(--muted)]">
                      <span>Bank hazırlığı</span>
                      <span>
                        {sub.publishedQuestions} / {sub.targetDimQuestions}
                      </span>
                    </div>
                    <ProgressBar value={sub.publishedQuestions} max={sub.targetDimQuestions} color={vis.color} height={9} />
                  </div>
                </DuoCard>
              );
            })}
          </div>

          {/* Right: Learning Path Topics & Lessons — Mobile App Unit Banner + 3D Nodes! */}
          <div className="xl:col-span-8 space-y-4">
            {selectedSubject && (() => {
              const vis = SUBJECT_VISUAL_MAP[selectedSubject.accentKey];
              const bannerFg = onAccent(vis.color);
              const isDarkFg = bannerFg === '#131F23';
              return (
                <div
                  className="rounded-[24px] p-5 flex flex-wrap items-center justify-between gap-4 border-2 border-black/10"
                  style={{
                    backgroundColor: vis.color,
                    color: bannerFg,
                    boxShadow: `0 5px 0 ${vis.shadow}`,
                  }}
                >
                  <div className="flex items-center gap-3.5 min-w-0">
                    <div
                      className={`w-12 h-12 rounded-2xl flex items-center justify-center shrink-0 ${
                        isDarkFg ? 'bg-black/12' : 'bg-white/20'
                      }`}
                    >
                      <img
                        src={vis.icon}
                        alt={selectedSubject.name}
                        className={`w-7 h-7 object-contain brightness-0 ${isDarkFg ? '' : 'invert'}`}
                      />
                    </div>
                    <div className="min-w-0">
                      <div className={`text-[11px] font-bold uppercase tracking-widest ${isDarkFg ? 'text-[#131F23]/75' : 'text-white/85'}`}>
                        BÖLMƏ {selectedSubject.ordinal} · ÖYRƏNMƏ XƏRİTƏSİ
                      </div>
                      <h3 className="text-xl font-bold leading-tight truncate">{selectedSubject.name}</h3>
                      <p className={`text-xs mt-0.5 truncate ${isDarkFg ? 'text-[#131F23]/85' : 'text-white/90'}`}>{selectedSubject.description}</p>
                    </div>
                  </div>
                  <TactileButton
                    variant="neutral"
                    size="sm"
                    className="!bg-white !text-[#1F2D36] !border-white/70 !shadow-[0_4px_0_rgba(0,0,0,0.18)] shrink-0"
                    icon={<Plus className="w-4 h-4" />}
                    onClick={openNewTopic}
                  >
                    Yeni mövzu
                  </TactileButton>
                </div>
              );
            })()}

            {/* Visual winding mini-preview of path nodes */}
            {selectedSubject && subjectTopics.length > 0 && (
              <div className="duo-surface-subtle px-5 py-4 flex items-center justify-center gap-4 sm:gap-7 flex-wrap">
                {subjectTopics.map((topic, idx) => (
                  <React.Fragment key={topic.id}>
                    <div className="flex flex-col items-center gap-1.5">
                      <IziPathNode
                        kind={!topic.published ? 'locked' : idx === 0 ? 'done' : 'active'}
                        color={SUBJECT_VISUAL_MAP[selectedSubject.accentKey].color}
                        shadow={SUBJECT_VISUAL_MAP[selectedSubject.accentKey].shadow}
                        label={topic.title}
                        size={48}
                      />
                      <span className="text-[10px] font-bold text-[var(--muted)] max-w-[78px] truncate">
                        {topic.title}
                      </span>
                    </div>
                    {topic.hasTopicChest && (
                      <div className="flex flex-col items-center gap-1.5">
                        <IziPathNode
                          kind="chest"
                          color="#FFBE32"
                          shadow="#D39410"
                          label={`Mövzu sandığı (+${topic.topicChestDiamonds} almaz)`}
                          size={44}
                        />
                        <span className="text-[10px] font-bold text-[#9A6500] dark:text-[#FFD666] inline-flex items-center gap-0.5">
                          +{topic.topicChestDiamonds}
                          <img src="/assets/icons/diamond.svg" alt="almaz" className="w-3 h-3" />
                        </span>
                      </div>
                    )}
                  </React.Fragment>
                ))}
              </div>
            )}

            <div className="space-y-4 relative">
              {subjectTopics.length === 0 && (
                <EmptyState
                  title="Bu fənn üzrə hələ mövzu yaradılmayıb"
                  description="İlk mövzunu əlavə edərək öyrənmə xəritəsini qurmağa başlaya bilərsiniz."
                  action={
                    <TactileButton variant="success" size="sm" icon={<Plus className="w-4 h-4" />} onClick={openNewTopic}>
                      İlk mövzunu yarat
                    </TactileButton>
                  }
                />
              )}
              {subjectTopics.map((topic, idx) => (
                <DuoCard key={topic.id} className="p-5">
                  <div className="flex flex-wrap items-start justify-between gap-3">
                    <div className="flex items-start gap-3.5 min-w-0">
                      <div
                        className="w-11 h-11 rounded-2xl flex items-center justify-center font-bold text-white shrink-0"
                        style={{
                          backgroundColor: selectedSubject
                            ? SUBJECT_VISUAL_MAP[selectedSubject.accentKey].color
                            : '#FF8D22',
                          boxShadow: `0 3px 0 ${
                            selectedSubject ? SUBJECT_VISUAL_MAP[selectedSubject.accentKey].shadow : '#D96900'
                          }`,
                        }}
                      >
                        {idx + 1}
                      </div>
                      <div className="min-w-0">
                        <div className="flex items-center gap-2 flex-wrap">
                          <h4 className="font-bold text-base">{topic.title}</h4>
                          {topic.published ? (
                            <Badge tone="green">
                              <CheckCircle2 className="w-3 h-3" /> Dərc olunub
                            </Badge>
                          ) : (
                            <Badge tone="gold">Qaralama</Badge>
                          )}
                          {topic.hasTopicChest && (
                            <Badge tone="blue">
                              <Gift className="w-3 h-3" /> Mövzu sandığı (+{topic.topicChestDiamonds} almaz)
                            </Badge>
                          )}
                        </div>
                        <p className="text-xs text-[var(--muted)] mt-0.5">{topic.subtitle}</p>
                        <div className="flex items-center gap-3 mt-1.5 text-xs font-semibold text-[var(--muted)]">
                          <span>{topic.publishedQuestions} sual</span>
                          <span>•</span>
                          <span>{topic.mockVariantsCount} ödənişli sınaq variantı</span>
                        </div>
                      </div>
                    </div>

                    <div className="flex items-center gap-1.5 flex-wrap">
                      <button
                        type="button"
                        disabled={idx === 0}
                        onClick={() => onMoveTopic(topic.id, 'up')}
                        aria-label={`${topic.title} yuxarı`}
                        className="p-2 rounded-xl border border-[var(--border)] text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)] disabled:opacity-35 cursor-pointer transition-colors"
                      >
                        <ArrowUp className="w-3.5 h-3.5" />
                      </button>
                      <button
                        type="button"
                        disabled={idx === subjectTopics.length - 1}
                        onClick={() => onMoveTopic(topic.id, 'down')}
                        aria-label={`${topic.title} aşağı`}
                        className="p-2 rounded-xl border border-[var(--border)] text-[var(--muted)] hover:bg-[var(--bg-elevated)] hover:text-[var(--ink)] disabled:opacity-35 cursor-pointer transition-colors"
                      >
                        <ArrowDown className="w-3.5 h-3.5" />
                      </button>
                      <TactileButton
                        size="sm"
                        variant="neutral"
                        icon={<Pencil className="w-3.5 h-3.5" />}
                        onClick={() => openEditTopic(topic)}
                      >
                        Redaktə
                      </TactileButton>
                      <TactileButton
                        size="sm"
                        variant="neutral"
                        icon={<BookOpen className="w-3.5 h-3.5" />}
                        onClick={() => onOpenQuestionsForTopic(topic.id)}
                      >
                        Suallar
                      </TactileButton>
                      <button
                        type="button"
                        onClick={() =>
                          setDeleteTarget({
                            kind: 'topic',
                            id: topic.id,
                            title: topic.title,
                            detail: `Bu mövzudakı ${topic.quizzes.length} dərs və əlaqəli suallar silinəcək.`,
                          })
                        }
                        aria-label={`${topic.title} sil`}
                        className="p-2 rounded-xl border border-[var(--border)] text-[var(--muted)] hover:bg-[#FF4B4B]/12 hover:text-[#FF4B4B] hover:border-[#FF4B4B]/40 cursor-pointer transition-colors"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                      <DuoSwitch
                        checked={topic.published}
                        onChange={(v) => onToggleTopic(topic.id, v)}
                        label={`${topic.title} dərc et`}
                      />
                    </div>
                  </div>

                  {/* Lessons inside topic */}
                  <div className="mt-4 pt-3.5 border-t-2 border-[var(--border)] space-y-2">
                    <div className="flex items-center justify-between mb-2">
                      <span className="text-xs font-bold uppercase tracking-wide text-[var(--muted)]">
                        Adi dərslər ({topic.quizzes.length})
                      </span>
                      <button
                        onClick={() => openNewQuiz(topic)}
                        className="text-xs font-bold text-[#0277BD] dark:text-[#5AD0FF] hover:underline inline-flex items-center gap-1 cursor-pointer"
                      >
                        <Plus className="w-3.5 h-3.5" /> Dərs əlavə et
                      </button>
                    </div>
                    {topic.quizzes.map((q) => (
                      <div
                        key={q.id}
                        className="flex flex-wrap items-center justify-between gap-2 px-3.5 py-2.5 rounded-2xl bg-[var(--bg-elevated)] border border-[var(--border)]"
                      >
                        <div className="flex items-center gap-2.5 min-w-0">
                          <span className="w-6 h-6 rounded-full bg-[#58CC02]/15 text-[#3A8F00] dark:text-[#7CE82C] text-xs font-bold flex items-center justify-center shrink-0">
                            {q.ordinal}
                          </span>
                          <div className="min-w-0">
                            <div className="text-sm font-bold truncate">{q.title}</div>
                            <div className="text-[11px] text-[var(--muted)] flex items-center gap-2">
                              <span className="inline-flex items-center gap-1">
                                <Clock className="w-3 h-3" /> {q.estimatedMinutes} dəq
                              </span>
                              <span>• {q.questionCount} sual</span>
                              <span>• Keçid ≥{q.passThresholdPct}%</span>
                              {q.averageScorePct > 0 && <span>• Orta: {q.averageScorePct}%</span>}
                            </div>
                          </div>
                        </div>
                        <div className="flex items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => openEditQuiz(topic, q)}
                            aria-label={`${q.title} redaktə et`}
                            className="p-1.5 rounded-xl text-[var(--muted)] hover:bg-[var(--bg-surface)] hover:text-[var(--ink)] cursor-pointer transition-colors"
                          >
                            <Pencil className="w-3.5 h-3.5" />
                          </button>
                          <button
                            type="button"
                            onClick={() =>
                              setDeleteTarget({
                                kind: 'quiz',
                                topicId: topic.id,
                                id: q.id,
                                title: q.title,
                                detail: `${topic.title} mövzusundakı bu dərs silinəcək.`,
                              })
                            }
                            aria-label={`${q.title} sil`}
                            className="p-1.5 rounded-xl text-[var(--muted)] hover:bg-[#FF4B4B]/12 hover:text-[#FF4B4B] cursor-pointer transition-colors"
                          >
                            <Trash2 className="w-3.5 h-3.5" />
                          </button>
                          <DuoSwitch
                            checked={q.published}
                            onChange={(v) => onToggleQuiz(topic.id, q.id, v)}
                            label={`${q.title} statusu`}
                          />
                        </div>
                      </div>
                    ))}
                  </div>
                </DuoCard>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* Create / Edit Track Modal */}
      <Modal
        open={trackModalOpen}
        onClose={() => setTrackModalOpen(false)}
        title={editingTrack ? 'İstiqaməti redaktə et' : 'Yeni istiqamət yarat'}
        subtitle="İmtahan hazırlıq istiqaməti (məs. Magistratura, MİQ, Doktorantura)"
      >
        <form onSubmit={handleSaveTrack} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <div className="sm:col-span-2">
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                İstiqamət adı
              </label>
              <input
                required
                value={trackName}
                onChange={(e) => setTrackName(e.target.value)}
                placeholder="məs. Doktorantura"
                className="duo-input"
              />
              {trackNameInvalid && (
                <p className="text-xs font-bold text-[#FF4B4B] mt-1 flex items-center gap-1">
                  <AlertCircle className="w-3.5 h-3.5" /> Placeholder ad istifadə edilə bilməz!
                </p>
              )}
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Kod (opsional)
              </label>
              <input
                value={trackCode}
                onChange={(e) => setTrackCode(e.target.value)}
                placeholder="DOKTORANTURA"
                className="duo-input uppercase"
              />
            </div>
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Qısa təsvir
            </label>
            <input
              value={trackSubtitle}
              onChange={(e) => setTrackSubtitle(e.target.value)}
              placeholder="məs. Xarici dil, fəlsəfə və ixtisas hazırlığı"
              className="duo-input"
            />
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Rəng və ikon
            </label>
            {renderAccentPicker(trackAccent, setTrackAccent)}
          </div>
          {!editingTrack && (
            <label className="flex items-center justify-between gap-3 p-3.5 rounded-2xl bg-[var(--bg-elevated)] border-2 border-[var(--border)] cursor-pointer">
              <div>
                <div className="text-sm font-bold">Dərhal aktiv et</div>
                <div className="text-xs text-[var(--muted)]">
                  Bağlı olduqda “Tezliklə” rejimində yaradılır.
                </div>
              </div>
              <DuoSwitch checked={trackPublished} onChange={setTrackPublished} />
            </label>
          )}
          <div className="flex justify-end gap-2 pt-2">
            <TactileButton variant="neutral" onClick={() => setTrackModalOpen(false)}>
              Ləğv et
            </TactileButton>
            <TactileButton type="submit" variant="success" disabled={!trackName.trim() || trackNameInvalid}>
              {editingTrack ? 'Yadda saxla' : 'İstiqamət əlavə et'}
            </TactileButton>
          </div>
        </form>
      </Modal>

      {/* Create / Edit Subject Modal */}
      <Modal
        open={subjectModalOpen}
        onClose={() => setSubjectModalOpen(false)}
        title={editingSubject ? 'Fənni redaktə et' : 'Yeni fənn yarat'}
        subtitle={`${activeTrack?.name ?? ''} istiqaməti üzrə`}
      >
        <form onSubmit={handleSaveSubject} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <div className="sm:col-span-2">
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Fənn adı
              </label>
              <input
                required
                value={subName}
                onChange={(e) => setSubName(e.target.value)}
                placeholder="məs. Riyaziyyat"
                className="duo-input"
              />
              {subNameInvalid && (
                <p className="text-xs font-bold text-[#FF4B4B] mt-1 flex items-center gap-1">
                  <AlertCircle className="w-3.5 h-3.5" /> Placeholder ad istifadə edilə bilməz!
                </p>
              )}
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Kod (opsional)
              </label>
              <input
                value={subCode}
                onChange={(e) => setSubCode(e.target.value)}
                placeholder="MATH"
                className="duo-input uppercase"
              />
            </div>
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Qısa təsvir
            </label>
            <input
              value={subDescription}
              onChange={(e) => setSubDescription(e.target.value)}
              placeholder="məs. Cəbr, həndəsə və məsələ həlli"
              className="duo-input"
            />
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Rəng və ikon
            </label>
            {renderAccentPicker(subAccent, setSubAccent)}
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Hədəf sual sayı
              </label>
              <input
                type="number"
                min={10}
                max={2000}
                value={subTargetQuestions}
                onChange={(e) => setSubTargetQuestions(Number(e.target.value))}
                className="duo-input"
              />
            </div>
            {!editingSubject && (
              <label className="flex items-center justify-between gap-3 px-3.5 py-2.5 rounded-2xl bg-[var(--bg-elevated)] border-2 border-[var(--border)] cursor-pointer self-end">
                <span className="text-xs font-bold">Dərc olunub</span>
                <DuoSwitch checked={subPublished} onChange={setSubPublished} />
              </label>
            )}
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <TactileButton variant="neutral" onClick={() => setSubjectModalOpen(false)}>
              Ləğv et
            </TactileButton>
            <TactileButton type="submit" variant="success" disabled={!subName.trim() || subNameInvalid}>
              {editingSubject ? 'Yadda saxla' : 'Fənn əlavə et'}
            </TactileButton>
          </div>
        </form>
      </Modal>

      {/* Create / Edit Topic Modal */}
      <Modal
        open={topicModalOpen}
        onClose={() => setTopicModalOpen(false)}
        title={editingTopic ? 'Mövzunu redaktə et' : 'Yeni mövzu yarat'}
        subtitle={`${selectedSubject?.name ?? ''} fənni üzrə öyrənmə xəritəsi`}
      >
        <form onSubmit={handleSaveTopic} className="space-y-4">
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Mövzu adı
            </label>
            <input
              required
              value={topicTitle}
              onChange={(e) => setTopicTitle(e.target.value)}
              placeholder="məs. Faiz və nisbət məsələləri"
              className="duo-input"
            />
            {topicTitleInvalid && (
              <p className="text-xs font-bold text-[#FF4B4B] mt-1 flex items-center gap-1">
                <AlertCircle className="w-3.5 h-3.5" /> Placeholder ("test", "demo" və s.) başlıq qadağandır!
              </p>
            )}
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Qısa təsvir
            </label>
            <input
              value={topicSubtitle}
              onChange={(e) => setTopicSubtitle(e.target.value)}
              placeholder="məs. Tənasüb, artım və endirim hesablamaları"
              className="duo-input"
            />
          </div>
          <label className="flex items-center justify-between gap-3 p-3.5 rounded-2xl bg-[var(--bg-elevated)] border-2 border-[var(--border)] cursor-pointer">
            <div>
              <div className="text-sm font-bold">Mövzu sandığı (+25 almaz)</div>
              <div className="text-xs text-[var(--muted)]">
                Cüt sıralı (2-ci, 4-cü... · 0-əsaslı tək indeks) və sonuncu olmayan mövzularda 1 dəfə verilir.
              </div>
              {topicChest && !editingTopic && (subjectTopics.length % 2 === 0) && (
                <div className="text-[11px] font-bold text-[#C45900] dark:text-[#FFA955] mt-1">
                  Qeyd: Bu mövzu #{subjectTopics.length + 1} (tək sıra) olacaq; app qaydasına görə sandıq yalnız cüt sırada və sonuncu olmayanda açılır.
                </div>
              )}
              {topicChest && editingTopic && (editingTopic.ordinal % 2 === 1 || editingTopic.ordinal === subjectTopics.length) && (
                <div className="text-[11px] font-bold text-[#C45900] dark:text-[#FFA955] mt-1">
                  Qeyd: #{editingTopic.ordinal} mövzu {editingTopic.ordinal === subjectTopics.length ? 'sonuncudur' : 'tək sıradadır'}; app qaydasına görə sandıq yalnız cüt sırada və sonuncu olmayanda açılır.
                </div>
              )}
            </div>
            <DuoSwitch checked={topicChest} onChange={setTopicChest} />
          </label>
          <div className="flex justify-end gap-2 pt-2">
            <TactileButton variant="neutral" onClick={() => setTopicModalOpen(false)}>
              Ləğv et
            </TactileButton>
            <TactileButton type="submit" variant="success" disabled={!topicTitle.trim() || topicTitleInvalid}>
              {editingTopic ? 'Yadda saxla' : 'Mövzu əlavə et'}
            </TactileButton>
          </div>
        </form>
      </Modal>

      {/* Create / Edit Quiz Modal */}
      <Modal
        open={Boolean(quizModalTopic)}
        onClose={() => setQuizModalTopic(null)}
        title={editingQuiz ? 'Dərsi redaktə et' : 'Yeni adi dərs əlavə et'}
        subtitle={quizModalTopic ? `${quizModalTopic.title} · Standart məşq mərhələsi` : ''}
      >
        <form onSubmit={handleSaveQuiz} className="space-y-4">
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
              Dərs adı
            </label>
            <input
              required
              value={quizTitle}
              onChange={(e) => setQuizTitle(e.target.value)}
              placeholder="məs. Qüvvət və kökaltı ardıcıllıqlar"
              className="duo-input"
            />
            {quizTitleInvalid && (
              <p className="text-xs font-bold text-[#FF4B4B] mt-1 flex items-center gap-1">
                <AlertCircle className="w-3.5 h-3.5" /> Placeholder başlıq istifadə edilə bilməz!
              </p>
            )}
          </div>
          <div className="grid grid-cols-3 gap-3">
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Müddət (dəq)
              </label>
              <input
                type="number"
                min={1}
                max={60}
                value={quizMinutes}
                onChange={(e) => setQuizMinutes(Number(e.target.value))}
                className="duo-input"
              />
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Sual sayı
              </label>
              <input
                type="number"
                min={1}
                max={50}
                value={quizQuestions}
                onChange={(e) => setQuizQuestions(Number(e.target.value))}
                className="duo-input"
              />
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                Keçid (%)
              </label>
              <input
                type="number"
                min={10}
                max={100}
                value={quizPassPct}
                onChange={(e) => setQuizPassPct(Number(e.target.value))}
                className="duo-input"
              />
            </div>
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <TactileButton variant="neutral" onClick={() => setQuizModalTopic(null)}>
              Ləğv et
            </TactileButton>
            <TactileButton type="submit" variant="success" disabled={!quizTitle.trim() || quizTitleInvalid}>
              {editingQuiz ? 'Yadda saxla' : 'Dərsi yarat'}
            </TactileButton>
          </div>
        </form>
      </Modal>

      {/* Delete Confirmation Modal */}
      <Modal
        open={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        title={`"${deleteTarget?.title ?? ''}" silinsin?`}
        subtitle="Bu əməliyyat geri qaytarıla bilməz."
        maxWidthClass="max-w-md"
      >
        <div className="space-y-4">
          <p className="text-sm text-[var(--muted)]">{deleteTarget?.detail}</p>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setDeleteTarget(null)}>
              Ləğv et
            </TactileButton>
            <TactileButton variant="danger" icon={<Trash2 className="w-4 h-4" />} onClick={handleConfirmDelete}>
              Bəli, sil
            </TactileButton>
          </div>
        </div>
      </Modal>
    </div>
  );
};
