import React, { useMemo, useState } from 'react';
import {
  Plus,
  Search,
  Upload,
  Eye,
  Trash2,
  Headphones,
  FileText,
  CheckCircle2,
  ShieldAlert,
  Image as ImageIcon,
  Archive,
} from 'lucide-react';
import { DuoCard, Badge, Drawer, Modal, SubjectBadgeIcon, EmptyState, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import type {
  AdminStoreState,
  ContentStatus,
  Question,
  QuestionDifficulty,
  QuestionType,
} from '../types/admin';

interface QuestionsViewProps {
  state: AdminStoreState;
  initialTopicFilter?: string;
  initialQuestionId?: string;
  onSaveQuestion: (
    q: Partial<Question> &
      Pick<Question, 'trackId' | 'subjectId' | 'topicId' | 'type' | 'difficulty' | 'prompt' | 'explanation' | 'poolTag'>,
  ) => Promise<void>;
  onUpdateStatus: (questionId: string, status: ContentStatus) => Promise<void>;
  onDelete: (questionId: string) => Promise<void>;
  onBulkImport: (items: Array<Omit<Question, 'id' | 'usageCount' | 'accuracyPct' | 'updatedAt' | 'updatedBy'>>) => Promise<void>;
}

const TYPE_LABEL: Record<QuestionType, { label: string; tone: 'blue' | 'purple' | 'orange' | 'teal' }> = {
  MCQ: { label: 'A–E Test', tone: 'blue' },
  OPEN_ENDED: { label: 'Açıq cavab', tone: 'purple' },
  LISTENING: { label: 'Dinləmə', tone: 'teal' },
  ESSAY: { label: 'Esse', tone: 'orange' },
};

const STATUS_LABEL: Record<ContentStatus, { label: string; tone: 'green' | 'gold' | 'blue' | 'slate' }> = {
  PUBLISHED: { label: 'Dərc olunub', tone: 'green' },
  IN_REVIEW: { label: 'Yoxlanışda', tone: 'blue' },
  DRAFT: { label: 'Qaralama', tone: 'gold' },
  ARCHIVED: { label: 'Arxiv', tone: 'slate' },
};

const EMPTY_OPTIONS = [
  { id: 'A', text: '' },
  { id: 'B', text: '' },
  { id: 'C', text: '' },
  { id: 'D', text: '' },
  { id: 'E', text: '' },
];

export const QuestionsView: React.FC<QuestionsViewProps> = ({
  state,
  initialTopicFilter,
  initialQuestionId,
  onSaveQuestion,
  onUpdateStatus,
  onDelete,
  onBulkImport,
}) => {
  const [search, setSearch] = useState('');
  const [subjectFilter, setSubjectFilter] = useState('ALL');
  const [topicFilter, setTopicFilter] = useState(initialTopicFilter ?? 'ALL');
  const [typeFilter, setTypeFilter] = useState('ALL');
  const [statusFilter, setStatusFilter] = useState('ALL');
  const [importOpen, setImportOpen] = useState(false);
  const [deleteTargetId, setDeleteTargetId] = useState<string | null>(null);
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [bulkDeleteOpen, setBulkDeleteOpen] = useState(false);

  const [editing, setEditing] = useState<Partial<Question> | null>(() => {
    if (initialQuestionId) {
      return state.questions.find((q) => q.id === initialQuestionId) ?? null;
    }
    return null;
  });

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return state.questions.filter((item) => {
      if (subjectFilter !== 'ALL' && item.subjectId !== subjectFilter) return false;
      if (topicFilter !== 'ALL' && item.topicId !== topicFilter) return false;
      if (typeFilter !== 'ALL' && item.type !== typeFilter) return false;
      if (statusFilter !== 'ALL' && item.status !== statusFilter) return false;
      if (q && !item.id.toLowerCase().includes(q) && !item.prompt.toLowerCase().includes(q)) return false;
      return true;
    });
  }, [state.questions, search, subjectFilter, topicFilter, typeFilter, statusFilter]);

  const toggleSelect = (id: string) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const allFilteredSelected = filtered.length > 0 && filtered.every((q) => selectedIds.has(q.id));

  const toggleSelectAll = () => {
    if (allFilteredSelected) setSelectedIds(new Set());
    else setSelectedIds(new Set(filtered.map((q) => q.id)));
  };

  const handleBulkStatus = async (status: ContentStatus) => {
    for (const id of Array.from(selectedIds)) {
      await onUpdateStatus(id, status);
    }
    setSelectedIds(new Set());
  };

  const handleBulkDelete = async () => {
    for (const id of Array.from(selectedIds)) {
      await onDelete(id);
    }
    setSelectedIds(new Set());
    setBulkDeleteOpen(false);
  };

  const openNew = () => {
    const defaultSubjectId = subjectFilter !== 'ALL' ? subjectFilter : state.subjects[0]?.id ?? 'sub_logic';
    const defaultSubject = state.subjects.find((s) => s.id === defaultSubjectId);
    const defaultTopicId =
      topicFilter !== 'ALL'
        ? topicFilter
        : state.topics.find((t) => t.subjectId === defaultSubjectId)?.id ?? '';
    setEditing({
      trackId: defaultSubject?.trackId ?? state.tracks[0]?.id ?? 'track_mag',
      subjectId: defaultSubjectId,
      topicId: defaultTopicId,
      type: 'MCQ',
      difficulty: 'MEDIUM',
      status: 'DRAFT',
      poolTag: 'PRACTICE',
      isExamBankOnly: false,
      prompt: '',
      imageUrl: '',
      options: EMPTY_OPTIONS.map((o) => ({ ...o })),
      correctOptionId: 'A',
      hint: '',
      explanation: '',
    });
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editing?.prompt?.trim() || !editing?.explanation?.trim() || !editing.subjectId) return;
    await onSaveQuestion({
      id: editing.id,
      trackId: editing.trackId ?? state.tracks[0]?.id ?? 'track_mag',
      subjectId: editing.subjectId,
      topicId: editing.topicId ?? '',
      type: (editing.type ?? 'MCQ') as QuestionType,
      difficulty: (editing.difficulty ?? 'MEDIUM') as QuestionDifficulty,
      status: (editing.status ?? 'DRAFT') as ContentStatus,
      poolTag: editing.poolTag ?? 'PRACTICE',
      isExamBankOnly: editing.poolTag !== 'PRACTICE',
      prompt: editing.prompt.trim(),
      options: editing.type === 'MCQ' || editing.type === 'LISTENING' ? editing.options ?? [] : [],
      correctOptionId: editing.correctOptionId,
      correctOpenAnswer: editing.correctOpenAnswer,
      hint: editing.hint,
      explanation: editing.explanation.trim(),
      audioUrl: editing.audioUrl?.trim() || undefined,
      imageUrl: editing.imageUrl?.trim() || undefined,
      minWords: editing.minWords,
      maxWords: editing.maxWords,
      rubricMaxScore: editing.rubricMaxScore,
    });
    setEditing(null);
  };

  const handleDemoImport = async () => {
    await onBulkImport([
      {
        trackId: 'track_mag',
        subjectId: 'sub_logic',
        topicId: 'topic_seq',
        type: 'MCQ',
        difficulty: 'MEDIUM',
        status: 'IN_REVIEW',
        prompt: 'Ardıcıllığı tamamla: 5, 10, 20, 40, ?',
        options: [
          { id: 'A', text: '60' },
          { id: 'B', text: '70' },
          { id: 'C', text: '80' },
          { id: 'D', text: '90' },
          { id: 'E', text: '100' },
        ],
        correctOptionId: 'C',
        hint: 'Hər hədd əvvəlkinin iki mislidir.',
        explanation: '5×2=10, 10×2=20, 20×2=40, 40×2=80.',
        isExamBankOnly: false,
        poolTag: 'PRACTICE',
      },
      {
        trackId: 'track_mag',
        subjectId: 'sub_inf',
        topicId: 'topic_num',
        type: 'OPEN_ENDED',
        difficulty: 'EASY',
        status: 'IN_REVIEW',
        prompt: 'İkilik say sistemindəki 1010 ədədinin onluq qarşılığını yazın.',
        options: [],
        correctOpenAnswer: '10',
        explanation: '1×8 + 0×4 + 1×2 + 0×1 = 10.',
        isExamBankOnly: true,
        poolTag: 'TOPIC_MOCK',
      },
    ]);
    setImportOpen(false);
  };

  const topicMap = useMemo(() => new Map(state.topics.map((t) => [t.id, t])), [state.topics]);
  const subjectMap = useMemo(() => new Map(state.subjects.map((s) => [s.id, s])), [state.subjects]);
  const editorSubjects = useMemo(
    () => state.subjects.filter((s) => !editing?.trackId || s.trackId === editing.trackId),
    [state.subjects, editing?.trackId],
  );
  const editorTopics = useMemo(
    () => state.topics.filter((t) => t.subjectId === editing?.subjectId),
    [state.topics, editing?.subjectId],
  );

  return (
    <div className="space-y-5 animate-view">
      {/* Mascot Header Toolbar */}
      <IziMascotBanner
        mood="study"
        eyebrow="Hazır Ol · İzi Sual Bankı"
        title="Sual Bankı və Redaktor"
        subtitle={`Cəmi ${state.questions.length} nümunə sual • MCQ, Açıq cavab, Dinləmə və DİM 2026 Esse dəstəyi. Hər suala klikləyib canlı mobil görünüşə baxa bilərsiniz.`}
        accentColor="#7C3AED"
        accentShadow="#5B21B6"
        compact
        actions={
          <>
            <TactileButton variant="neutral" size="sm" icon={<Upload className="w-4 h-4" />} onClick={() => setImportOpen(true)}>
              CSV / JSON İmport
            </TactileButton>
            <TactileButton variant="orange" size="sm" icon={<Plus className="w-4 h-4" />} onClick={openNew}>
              Yeni sual
            </TactileButton>
          </>
        }
      />

      {/* Filters */}
      <DuoCard className="p-4">
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-3 items-center">
          <div className="relative flex items-center lg:col-span-2">
            <Search className="w-4 h-4 text-[var(--muted)] pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="ID və ya sual mətni üzrə axtar..."
              className="duo-input !pl-9"
            />
          </div>
          <select
            value={subjectFilter}
            onChange={(e) => {
              setSubjectFilter(e.target.value);
              setTopicFilter('ALL');
            }}
            className="duo-input"
            aria-label="Fənn filtri"
          >
            <option value="ALL">Bütün fənlər</option>
            {state.subjects.map((s) => {
              const tr = state.tracks.find((t) => t.id === s.trackId);
              return (
                <option key={s.id} value={s.id}>
                  {s.name}{tr && tr.id !== 'track_mag' ? ` (${tr.name})` : ''}
                </option>
              );
            })}
          </select>
          <select value={topicFilter} onChange={(e) => setTopicFilter(e.target.value)} className="duo-input" aria-label="Mövzu filtri">
            <option value="ALL">Bütün mövzular</option>
            {state.topics
              .filter((t) => subjectFilter === 'ALL' || t.subjectId === subjectFilter)
              .map((t) => (
                <option key={t.id} value={t.id}>{t.title}</option>
              ))}
          </select>
          <select value={typeFilter} onChange={(e) => setTypeFilter(e.target.value)} className="duo-input" aria-label="Sual tipi filtri">
            <option value="ALL">Bütün tiplər</option>
            <option value="MCQ">A–E Test</option>
            <option value="OPEN_ENDED">Açıq cavab</option>
            <option value="LISTENING">Dinləmə</option>
            <option value="ESSAY">Esse</option>
          </select>
        </div>
        <div className="mt-3 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2 text-xs font-bold flex-wrap">
            <label className="inline-flex items-center gap-1.5 mr-2 cursor-pointer select-none text-[var(--muted)] hover:text-[var(--ink)]">
              <input
                type="checkbox"
                checked={allFilteredSelected}
                onChange={toggleSelectAll}
                className="w-4 h-4 accent-[#7C3AED] rounded cursor-pointer"
              />
              Hamısını seç
            </label>
            <span className="text-[var(--muted)]">Status:</span>
            {([
              { id: 'ALL', label: 'Hamısı' },
              { id: 'PUBLISHED', label: 'Dərc olunub' },
              { id: 'IN_REVIEW', label: 'Yoxlanışda' },
              { id: 'DRAFT', label: 'Qaralama' },
              { id: 'ARCHIVED', label: 'Arxiv' },
            ] as const).map((st) => (
              <button
                key={st.id}
                type="button"
                onClick={() => setStatusFilter(st.id)}
                className={`px-2.5 py-1 rounded-full border cursor-pointer transition-colors ${
                  statusFilter === st.id
                    ? 'bg-[#1CB0F6] border-[#1899D6] text-[#131F23]'
                    : 'bg-[var(--bg-elevated)] border-[var(--border)] text-[var(--muted)] hover:text-[var(--ink)]'
                }`}
              >
                {st.label}
              </button>
            ))}
          </div>
          {topicFilter !== 'ALL' && (
            <div className="flex items-center gap-2 text-xs font-bold">
              <Badge tone="blue">{topicMap.get(topicFilter)?.title ?? topicFilter}</Badge>
              <button onClick={() => setTopicFilter('ALL')} className="text-[#C62828] dark:text-[#FF8080] hover:underline cursor-pointer">
                Təmizlə
              </button>
            </div>
          )}
        </div>
      </DuoCard>

      {/* Bulk Action Bar */}
      {selectedIds.size > 0 && (
        <DuoCard className="p-3.5 bg-[#7C3AED]/10 border-[#7C3AED]/40 flex flex-wrap items-center justify-between gap-3">
          <div className="text-sm font-bold text-[#5B21B6] dark:text-[#C4B5FD]">
            {selectedIds.size} sual seçilib
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <TactileButton size="sm" variant="success" icon={<CheckCircle2 className="w-3.5 h-3.5" />} onClick={() => handleBulkStatus('PUBLISHED')}>
              Dərc et
            </TactileButton>
            <TactileButton size="sm" variant="neutral" onClick={() => handleBulkStatus('DRAFT')}>
              Qaralama
            </TactileButton>
            <TactileButton size="sm" variant="neutral" icon={<Archive className="w-3.5 h-3.5" />} onClick={() => handleBulkStatus('ARCHIVED')}>
              Arxiv
            </TactileButton>
            <TactileButton size="sm" variant="danger" icon={<Trash2 className="w-3.5 h-3.5" />} onClick={() => setBulkDeleteOpen(true)}>
              Sil
            </TactileButton>
            <button
              type="button"
              onClick={() => setSelectedIds(new Set())}
              className="text-xs font-bold text-[var(--muted)] hover:underline ml-1 cursor-pointer"
            >
              Ləğv et
            </button>
          </div>
        </DuoCard>
      )}

      {/* Questions List */}
      {filtered.length === 0 ? (
        <EmptyState
          title="Bu filtrə uyğun sual tapılmadı"
          description="Başqa axtarış sözü sınayın və ya yeni sual əlavə edin."
          action={<TactileButton variant="orange" onClick={openNew}>Yeni sual yarat</TactileButton>}
        />
      ) : (
        <div className="space-y-3">
          {filtered.map((q) => {
            const sub = subjectMap.get(q.subjectId);
            const topic = topicMap.get(q.topicId);
            const tMeta = TYPE_LABEL[q.type];
            const sMeta = STATUS_LABEL[q.status];
            const isChecked = selectedIds.has(q.id);
            return (
              <DuoCard
                key={q.id}
                interactive
                onClick={() => setEditing(JSON.parse(JSON.stringify(q)))}
                className={`p-4 ${isChecked ? 'border-[#7C3AED] ring-2 ring-[#7C3AED]/20' : ''}`}
              >
                <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                  <div className="flex items-start gap-3 min-w-0">
                    <div className="pt-2.5 shrink-0" onClick={(e) => e.stopPropagation()}>
                      <input
                        type="checkbox"
                        checked={isChecked}
                        onChange={() => toggleSelect(q.id)}
                        aria-label={`${q.id} seç`}
                        className="w-4 h-4 accent-[#7C3AED] rounded cursor-pointer"
                      />
                    </div>
                    <SubjectBadgeIcon accentKey={sub?.accentKey ?? 'general'} size={40} />
                    <div className="min-w-0">
                      <div className="flex items-center gap-2 flex-wrap">
                        <span className="text-xs font-bold px-2 py-0.5 rounded-lg bg-[var(--bg-elevated)] border border-[var(--border)]">
                          {q.id}
                        </span>
                        <Badge tone={tMeta.tone}>{tMeta.label}</Badge>
                        <Badge tone={sMeta.tone}>{sMeta.label}</Badge>
                        <Badge tone={q.isExamBankOnly ? 'purple' : 'slate'}>
                          {q.poolTag === 'PRACTICE' ? 'Pulsuz məşq' : q.poolTag}
                        </Badge>
                        {q.imageUrl && (
                          <Badge tone="teal">
                            <ImageIcon className="w-3 h-3" /> Şəkil
                          </Badge>
                        )}
                      </div>
                      <p className="text-sm font-bold mt-1.5 line-clamp-2">{q.prompt}</p>
                      <div className="flex items-center gap-3 mt-1 text-xs text-[var(--muted)] flex-wrap">
                        <span>{sub?.name ?? 'Fənn seçilməyib'} • {topic?.title ?? 'Mövzu seçilməyib'}</span>
                        {q.usageCount > 0 && <span>• {q.usageCount.toLocaleString()} həll ({q.accuracyPct}% düzgün)</span>}
                        <span>• {formatRelativeTime(q.updatedAt)}</span>
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center gap-2 shrink-0">
                    <TactileButton
                      size="sm"
                      variant="neutral"
                      icon={<Eye className="w-3.5 h-3.5" />}
                      onClick={(e) => {
                        e.stopPropagation();
                        setEditing(JSON.parse(JSON.stringify(q)));
                      }}
                    >
                      Bax / Redaktə
                    </TactileButton>
                  </div>
                </div>
              </DuoCard>
            );
          })}
        </div>
      )}

      {/* Editor Drawer WITH Live İzi Mobile Quiz Preview */}
      <Drawer
        open={Boolean(editing)}
        onClose={() => setEditing(null)}
        title={editing?.id ? `Sual Redaktoru · ${editing.id}` : 'Yeni Sual Yarat'}
        subtitle="Sağ tərəfdə mobil tətbiqdəki İzi görünüşünü canlı izləyə bilərsiniz"
        widthClass="max-w-5xl"
      >
        {editing && (
          <form onSubmit={handleSave} className="grid grid-cols-1 lg:grid-cols-12 gap-6">
            {/* Left: Form */}
            <div className="lg:col-span-7 space-y-4">
              <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">İstiqamət</label>
                  <select
                    value={editing.trackId ?? state.tracks[0]?.id ?? ''}
                    onChange={(e) => {
                      const nextTrackId = e.target.value;
                      const firstSub = state.subjects.find((s) => s.trackId === nextTrackId);
                      const firstTopic = firstSub ? state.topics.find((t) => t.subjectId === firstSub.id) : undefined;
                      setEditing({
                        ...editing,
                        trackId: nextTrackId,
                        subjectId: firstSub?.id ?? '',
                        topicId: firstTopic?.id ?? '',
                      });
                    }}
                    className="duo-input"
                  >
                    {state.tracks.map((tr) => (
                      <option key={tr.id} value={tr.id}>{tr.name}</option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Fənn</label>
                  <select
                    required
                    value={editing.subjectId ?? ''}
                    onChange={(e) => {
                      const firstTopic = state.topics.find((t) => t.subjectId === e.target.value);
                      setEditing({ ...editing, subjectId: e.target.value, topicId: firstTopic?.id ?? '' });
                    }}
                    className="duo-input"
                  >
                    {editorSubjects.length === 0 ? (
                      <option value="">Bu istiqamətdə fənn yoxdur</option>
                    ) : (
                      editorSubjects.map((s) => (
                        <option key={s.id} value={s.id}>{s.name}</option>
                      ))
                    )}
                  </select>
                </div>
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Mövzu</label>
                  <select
                    value={editing.topicId ?? ''}
                    onChange={(e) => setEditing({ ...editing, topicId: e.target.value })}
                    className="duo-input"
                  >
                    {editorTopics.length === 0 ? (
                      <option value="">Mövzu yoxdur</option>
                    ) : (
                      editorTopics.map((t) => (
                        <option key={t.id} value={t.id}>{t.title}</option>
                      ))
                    )}
                  </select>
                </div>
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Sual tipi</label>
                  <select
                    value={editing.type}
                    onChange={(e) => {
                      const nextType = e.target.value as QuestionType;
                      setEditing({
                        ...editing,
                        type: nextType,
                        options: nextType === 'MCQ' || nextType === 'LISTENING'
                          ? (editing.options?.length ? editing.options : EMPTY_OPTIONS.map((o) => ({ ...o })))
                          : [],
                      });
                    }}
                    className="duo-input"
                  >
                    <option value="MCQ">A–E Test</option>
                    <option value="OPEN_ENDED">Açıq cavab</option>
                    <option value="LISTENING">Dinləmə (Audio)</option>
                    <option value="ESSAY">Esse (0–5 bal)</option>
                  </select>
                </div>
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Çətinlik</label>
                  <select
                    value={editing.difficulty}
                    onChange={(e) => setEditing({ ...editing, difficulty: e.target.value as QuestionDifficulty })}
                    className="duo-input"
                  >
                    <option value="EASY">Asan</option>
                    <option value="MEDIUM">Orta</option>
                    <option value="HARD">Çətin</option>
                  </select>
                </div>
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Bank / Hovuz</label>
                  <select
                    value={editing.poolTag}
                    onChange={(e) => setEditing({ ...editing, poolTag: e.target.value as Question['poolTag'] })}
                    className="duo-input"
                  >
                    <option value="PRACTICE">Pulsuz məşq</option>
                    <option value="DIAGNOSTIC">Diaqnostika (19q)</option>
                    <option value="CUSTOM_PRACTICE">Fərdi məşq (20q)</option>
                    <option value="TOPIC_MOCK">Mövzu sınağı</option>
                    <option value="GENERAL_MOCK">Ümumi sınaq (95q)</option>
                  </select>
                </div>
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Status</label>
                  <select
                    value={editing.status}
                    onChange={(e) => setEditing({ ...editing, status: e.target.value as ContentStatus })}
                    className="duo-input"
                  >
                    <option value="DRAFT">Qaralama</option>
                    <option value="IN_REVIEW">Yoxlanışda</option>
                    <option value="PUBLISHED">Dərc olunub</option>
                    <option value="ARCHIVED">Arxiv</option>
                  </select>
                </div>
                <div className="col-span-2 sm:col-span-3">
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Şəkil URL (opsional)</label>
                  <input
                    value={editing.imageUrl ?? ''}
                    onChange={(e) => setEditing({ ...editing, imageUrl: e.target.value })}
                    placeholder="/images/sual-sekli.png"
                    className="duo-input"
                  />
                </div>
              </div>

              <div>
                <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Sualın mətni</label>
                <textarea
                  required
                  rows={3}
                  value={editing.prompt ?? ''}
                  onChange={(e) => setEditing({ ...editing, prompt: e.target.value })}
                  placeholder="Sualı aydın və səhvsiz daxil edin..."
                  className="duo-input resize-none"
                />
              </div>

              {editing.type === 'LISTENING' && (
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Audio fayl URL (Cloudflare R2)</label>
                  <input
                    value={editing.audioUrl ?? ''}
                    onChange={(e) => setEditing({ ...editing, audioUrl: e.target.value })}
                    placeholder="https://cdn.hazirol.az/audio/..."
                    className="duo-input"
                  />
                </div>
              )}

              {(editing.type === 'MCQ' || editing.type === 'LISTENING') && (
                <div className="space-y-2">
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block">
                    Variantlar (düzgün cavabı işarələyin)
                  </label>
                  {(editing.options ?? EMPTY_OPTIONS).map((opt, idx) => {
                    const isCorrect = editing.correctOptionId === opt.id;
                    return (
                      <div key={opt.id} className="flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => setEditing({ ...editing, correctOptionId: opt.id })}
                          className={`w-10 h-10 rounded-xl font-bold border-2 shrink-0 cursor-pointer transition-colors ${
                            isCorrect
                              ? 'bg-[#58CC02] border-[#46A302] text-white'
                              : 'bg-[var(--bg-elevated)] border-[var(--border)] text-[var(--muted)]'
                          }`}
                          title="Düzgün cavab kimi seç"
                        >
                          {opt.id}
                        </button>
                        <input
                          value={opt.text}
                          onChange={(e) => {
                            const next = [...(editing.options ?? EMPTY_OPTIONS)];
                            next[idx] = { ...opt, text: e.target.value };
                            setEditing({ ...editing, options: next });
                          }}
                          placeholder={`${opt.id} variantı`}
                          className="duo-input"
                        />
                      </div>
                    );
                  })}
                </div>
              )}

              {editing.type === 'OPEN_ENDED' && (
                <div>
                  <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Düzgün açıq cavab</label>
                  <input
                    value={editing.correctOpenAnswer ?? ''}
                    onChange={(e) => setEditing({ ...editing, correctOpenAnswer: e.target.value })}
                    placeholder="məs. 56"
                    className="duo-input"
                  />
                </div>
              )}

              {editing.type === 'ESSAY' && (
                <div className="grid grid-cols-3 gap-3">
                  <div>
                    <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Min söz</label>
                    <input type="number" value={editing.minWords ?? 150} onChange={(e) => setEditing({ ...editing, minWords: Number(e.target.value) })} className="duo-input" />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Max söz</label>
                    <input type="number" value={editing.maxWords ?? 250} onChange={(e) => setEditing({ ...editing, maxWords: Number(e.target.value) })} className="duo-input" />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Max bal</label>
                    <input type="number" value={editing.rubricMaxScore ?? 5} onChange={(e) => setEditing({ ...editing, rubricMaxScore: Number(e.target.value) })} className="duo-input" />
                  </div>
                </div>
              )}

              <div>
                <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">İpucu (10 almazlıq HINT)</label>
                <input
                  value={editing.hint ?? ''}
                  onChange={(e) => setEditing({ ...editing, hint: e.target.value })}
                  placeholder="Cavabı demədən yönləndirici ipucu..."
                  className="duo-input"
                />
              </div>

              <div>
                <label className="text-[11px] font-bold uppercase text-[var(--muted)] block mb-1">Ətraflı izah</label>
                <textarea
                  required
                  rows={3}
                  value={editing.explanation ?? ''}
                  onChange={(e) => setEditing({ ...editing, explanation: e.target.value })}
                  placeholder="Həll qaydası — tələbəyə izah ekranında göstəriləcək"
                  className="duo-input resize-none"
                />
              </div>

              <div className="flex flex-wrap items-center justify-between gap-3 pt-2 border-t-2 border-[var(--border)]">
                <div className="flex gap-2">
                  {editing.id && (
                    <>
                      <TactileButton
                        size="sm"
                        variant="danger"
                        icon={<Trash2 className="w-3.5 h-3.5" />}
                        onClick={() => setDeleteTargetId(editing.id!)}
                      >
                        Sil
                      </TactileButton>
                      {editing.status !== 'PUBLISHED' && (
                        <TactileButton
                          size="sm"
                          variant="success"
                          icon={<CheckCircle2 className="w-3.5 h-3.5" />}
                          onClick={async () => {
                            await onUpdateStatus(editing.id!, 'PUBLISHED');
                            setEditing({ ...editing, status: 'PUBLISHED' });
                          }}
                        >
                          Dərc et
                        </TactileButton>
                      )}
                    </>
                  )}
                </div>
                <div className="flex gap-2">
                  <TactileButton variant="neutral" onClick={() => setEditing(null)}>Ləğv et</TactileButton>
                  <TactileButton type="submit" variant="orange">Yadda saxla</TactileButton>
                </div>
              </div>
            </div>

            {/* Right: Live Mobile Quiz Preview (İzi Dark Mode Phone Frame!) */}
            <div className="lg:col-span-5">
              <div className="sticky top-0">
                <div className="text-xs font-bold uppercase tracking-wide text-[var(--muted)] mb-2 text-center">
                  Mobil Önizləmə (Hazır Ol · İzi)
                </div>
                <div className="mx-auto max-w-[320px] rounded-[34px] border-[6px] border-[#29363F] bg-[#131F23] text-[#F5F7FA] p-4 shadow-2xl space-y-4">
                  {/* Top progress bar */}
                  <div className="flex items-center gap-2.5">
                    <span className="text-[#91A1AB] text-lg font-bold">×</span>
                    <div className="flex-1 h-3 rounded-full bg-[#29363F] overflow-hidden">
                      <div className="w-3/5 h-full rounded-full bg-[#FFBE32]" />
                    </div>
                    <span className="text-xs font-bold text-[#FF8D22] inline-flex items-center gap-1">
                      <img src="/assets/images/izi_energy.png" alt="Enerji" className="w-5 h-5 object-contain" />
                      19
                    </span>
                  </div>

                  {/* Mascot bubble */}
                  <div className="flex items-start gap-2.5">
                    <img src="/assets/images/izi_face.png" alt="İzi" className="w-10 h-10 object-contain shrink-0" />
                    <div className="rounded-2xl bg-[#1F2933] border border-[#34434B] p-3 text-sm font-semibold leading-snug flex-1">
                      {editing.prompt?.trim() || 'Sual mətnini yazdıqca burada canlı görünəcək...'}
                    </div>
                  </div>

                  {editing.imageUrl?.trim() && (
                    <div className="rounded-2xl overflow-hidden border border-[#34434B] bg-[#1F2933]">
                      <img
                        src={editing.imageUrl.trim()}
                        alt="Sual şəkli"
                        className="w-full max-h-36 object-contain"
                      />
                    </div>
                  )}

                  {editing.type === 'LISTENING' && (
                    <div className="rounded-2xl bg-[#1CB0F6]/15 border border-[#1CB0F6]/40 px-3 py-2.5 flex items-center gap-2 text-xs font-bold text-[#5AD0FF]">
                      <Headphones className="w-4 h-4" /> Dinləmə faylı: {editing.audioUrl ? 'Hazırdır' : 'URL yoxdur'}
                    </div>
                  )}

                  {editing.type === 'ESSAY' ? (
                    <div className="rounded-2xl bg-[#1F2933] border-2 border-[#34434B] p-3 text-xs text-[#91A1AB] space-y-2">
                      <div className="flex items-center gap-1.5 text-[#FFBE32] font-bold">
                        <FileText className="w-4 h-4" /> Esse sahəsi ({editing.minWords ?? 150}–{editing.maxWords ?? 250} söz)
                      </div>
                      <div className="h-16 rounded-xl bg-[#131F23] border border-[#34434B] p-2">Tələbə cavabını bura yazacaq...</div>
                    </div>
                  ) : editing.type === 'OPEN_ENDED' ? (
                    <div className="rounded-2xl bg-[#1F2933] border-2 border-[#58CC02] p-3 text-center">
                      <div className="text-[10px] text-[#91A1AB] uppercase font-bold">Düzgün cavab</div>
                      <div className="text-lg font-bold text-[#58CC02] mt-0.5">{editing.correctOpenAnswer || '—'}</div>
                    </div>
                  ) : (
                    <div className="space-y-2">
                      {(editing.options ?? EMPTY_OPTIONS).map((opt) => {
                        const correct = editing.correctOptionId === opt.id;
                        return (
                          <div
                            key={opt.id}
                            className={`flex items-center gap-2.5 px-3 py-2 rounded-2xl border-2 text-xs font-semibold ${
                              correct
                                ? 'bg-[#193310] border-[#58CC02] text-[#8CE943]'
                                : 'bg-[#1F2933] border-[#34434B] text-[#F5F7FA]'
                            }`}
                          >
                            <span
                              className={`w-6 h-6 rounded-lg flex items-center justify-center font-bold text-[11px] shrink-0 ${
                                correct ? 'bg-[#58CC02] text-white' : 'bg-[#29363F] text-[#91A1AB]'
                              }`}
                            >
                              {opt.id}
                            </span>
                            <span className="truncate">{opt.text || `${opt.id} variantı`}</span>
                          </div>
                        );
                      })}
                    </div>
                  )}

                  {editing.hint && (
                    <div className="rounded-xl bg-[#332A14] border border-[#FFBE32]/40 px-3 py-2 text-[11px] text-[#FFD666] flex items-start gap-2">
                      <img src="/assets/icons/hint_bulb.svg" alt="" className="w-4 h-4 shrink-0 mt-0.5" />
                      <span>{editing.hint}</span>
                    </div>
                  )}

                  <div className="rounded-2xl bg-[#193310] border border-[#46A302] p-3 text-[11px] text-[#B8F28B]">
                    <div className="font-bold text-[#58CC02] mb-0.5 flex items-center gap-1.5">
                      <img src="/assets/icons/status_correct.svg" alt="" className="w-4 h-4" /> İzah
                    </div>
                    {editing.explanation || 'İzah mətni daxil edildikdə burada görünəcək.'}
                  </div>
                </div>
              </div>
            </div>
          </form>
        )}
      </Drawer>

      {/* Delete Confirmation Modal */}
      <Modal
        open={Boolean(deleteTargetId)}
        onClose={() => setDeleteTargetId(null)}
        title="Sualı silmək istəyirsiniz?"
        subtitle={deleteTargetId ?? ''}
        maxWidthClass="max-w-md"
      >
        <div className="space-y-4">
          <p className="text-sm text-[var(--muted)]">
            Bu sual lokal sual bankından silinəcək və dərc edilmişdirsə fənn/mövzu sayğacı yenilənəcək.
          </p>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setDeleteTargetId(null)}>Ləğv et</TactileButton>
            <TactileButton
              variant="danger"
              icon={<Trash2 className="w-4 h-4" />}
              onClick={async () => {
                if (!deleteTargetId) return;
                await onDelete(deleteTargetId);
                setDeleteTargetId(null);
                setEditing(null);
              }}
            >
              Bəli, sil
            </TactileButton>
          </div>
        </div>
      </Modal>

      {/* Bulk Delete Confirmation Modal */}
      <Modal
        open={bulkDeleteOpen}
        onClose={() => setBulkDeleteOpen(false)}
        title={`${selectedIds.size} sual silinsin?`}
        subtitle="Bu əməliyyat geri qaytarıla bilməz."
        maxWidthClass="max-w-md"
      >
        <div className="space-y-4">
          <p className="text-sm text-[var(--muted)]">
            Seçilmiş bütün suallar lokal sual bankından silinəcək və sayğaclar yenilənəcək.
          </p>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setBulkDeleteOpen(false)}>Ləğv et</TactileButton>
            <TactileButton variant="danger" icon={<Trash2 className="w-4 h-4" />} onClick={handleBulkDelete}>
              Bəli, hamısını sil
            </TactileButton>
          </div>
        </div>
      </Modal>

      {/* Bulk Import Modal */}
      <Modal
        open={importOpen}
        onClose={() => setImportOpen(false)}
        title="Toplu Sual İmportu (Mock)"
        subtitle="Sandboxed CSV / XLSX / JSON parser — formula injection təmizləməsi ilə"
      >
        <div className="space-y-4">
          <div className="rounded-2xl border-2 border-dashed border-[var(--border-strong)] bg-[var(--bg-elevated)] p-6 text-center">
            <Upload className="w-8 h-8 text-[#1CB0F6] mx-auto mb-2" />
            <div className="font-bold text-sm">CSV və ya JSON faylı sürüşdürüb buraxın</div>
            <p className="text-xs text-[var(--muted)] mt-1">
              `correctOptionId` və `explanation` boş olan sətirlər avtomatik olaraq DRAFT statusunda saxlanacaq.
            </p>
          </div>
          <div className="rounded-2xl bg-[#FFBE32]/15 border border-[#FFBE32]/40 p-3.5 flex items-start gap-2.5 text-xs">
            <ShieldAlert className="w-4 h-4 text-[#9A6500] shrink-0 mt-0.5" />
            <span>
              Təhlükəsizlik qaydası: `=`, `+`, `-`, `@` ilə başlayan hüceyrələr backend parser-də avtomatik zərərsizləşdirilir.
            </span>
          </div>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setImportOpen(false)}>Ləğv et</TactileButton>
            <TactileButton variant="info" onClick={handleDemoImport}>
              2 nümunə sualı import et
            </TactileButton>
          </div>
        </div>
      </Modal>
    </div>
  );
};
