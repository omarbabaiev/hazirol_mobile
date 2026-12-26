import React, { useMemo, useState } from 'react';
import { Plus, Clock, CheckCircle2, AlertTriangle, Sparkles, Lock, Pencil, Trash2 } from 'lucide-react';
import { DuoCard, Badge, DuoSwitch, ProgressBar, Modal } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import type { AdminStoreState, ExamProduct, ExamProductType } from '../types/admin';

interface ExamsViewProps {
  state: AdminStoreState;
  onTogglePublished: (examId: string, published: boolean) => Promise<void>;
  onSaveProduct: (
    product: Partial<ExamProduct> & Pick<ExamProduct, 'trackId' | 'type' | 'title' | 'questionCount' | 'durationMinutes' | 'priceDiamonds'>,
  ) => Promise<void>;
  onDeleteProduct: (examId: string) => Promise<void>;
}

const TYPE_META: Record<ExamProductType, { label: string; tone: 'green' | 'blue' | 'purple' | 'orange' | 'gold' | 'teal' }> = {
  DIAGNOSTIC: { label: 'Pulsuz Diaqnostika', tone: 'green' },
  CUSTOM_PRACTICE: { label: 'Fərdi Məşq', tone: 'blue' },
  TOPIC_MOCK: { label: 'Mövzu Sınağı', tone: 'teal' },
  TOPIC_BUNDLE_3: { label: '3-lü Dəst', tone: 'purple' },
  GENERAL_MOCK: { label: 'Ümumi Sınaq (DİM)', tone: 'orange' },
  ESSAY_STAGE: { label: 'Esse Mərhələsi', tone: 'gold' },
};

export const ExamsView: React.FC<ExamsViewProps> = ({ state, onTogglePublished, onSaveProduct, onDeleteProduct }) => {
  const [modalOpen, setModalOpen] = useState(false);
  const [editingExamId, setEditingExamId] = useState<string | undefined>();
  const [trackId, setTrackId] = useState(state.tracks[0]?.id ?? 'track_mag');
  const [title, setTitle] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [type, setType] = useState<ExamProductType>('TOPIC_MOCK');
  const [questionCount, setQuestionCount] = useState(15);
  const [readyQuestions, setReadyQuestions] = useState(0);
  const [durationMinutes, setDurationMinutes] = useState(20);
  const [priceDiamonds, setPriceDiamonds] = useState(70);
  const [originalPriceDiamonds, setOriginalPriceDiamonds] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<ExamProduct | null>(null);

  const trackMap = useMemo(() => new Map(state.tracks.map((t) => [t.id, t])), [state.tracks]);

  const livePoolCounts = useMemo(() => {
    const counts = new Map<string, number>();
    for (const q of state.questions) {
      if (q.status === 'ARCHIVED') continue;
      const key = `${q.trackId}__${q.poolTag}`;
      counts.set(key, (counts.get(key) ?? 0) + 1);
    }
    return counts;
  }, [state.questions]);

  const openNewExam = () => {
    setEditingExamId(undefined);
    setTrackId(state.tracks[0]?.id ?? 'track_mag');
    setTitle('');
    setSubtitle('');
    setType('TOPIC_MOCK');
    setQuestionCount(15);
    setReadyQuestions(0);
    setDurationMinutes(20);
    setPriceDiamonds(70);
    setOriginalPriceDiamonds('');
    setModalOpen(true);
  };

  const openEditExam = (exam: ExamProduct) => {
    setEditingExamId(exam.id);
    setTrackId(exam.trackId);
    setTitle(exam.title);
    setSubtitle(exam.subtitle);
    setType(exam.type);
    setQuestionCount(exam.questionCount);
    setReadyQuestions(exam.readyQuestions);
    setDurationMinutes(exam.durationMinutes);
    setPriceDiamonds(exam.priceDiamonds);
    setOriginalPriceDiamonds(exam.originalPriceDiamonds ? String(exam.originalPriceDiamonds) : '');
    setModalOpen(true);
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;
    const origNum = Number(originalPriceDiamonds);
    await onSaveProduct({
      id: editingExamId,
      trackId,
      type,
      title: title.trim(),
      subtitle: subtitle.trim() || `${questionCount} sual · ${durationMinutes} dəqiqə · İzahlar pulsuz`,
      questionCount,
      durationMinutes,
      priceDiamonds,
      originalPriceDiamonds: origNum > 0 ? origNum : undefined,
      readyQuestions: Math.min(questionCount, Math.max(0, readyQuestions)),
      requiredQuestions: questionCount,
      includesEssay: type === 'ESSAY_STAGE',
    });
    setEditingExamId(undefined);
    setTitle('');
    setSubtitle('');
    setModalOpen(false);
  };

  return (
    <div className="space-y-6 animate-view">
      {/* Header with Starring İzi Mascot */}
      <IziMascotBanner
        mood="star"
        eyebrow="DİM 2026 Magistratura"
        title="Sınaqlar və Mövzu Dəstləri"
        subtitle="Vahid almaz balansı • Ödənişli sınaqlar xəritəni bağlamır, enerji tutmur və liqa XP-si vermir."
        accentColor="#FFBE32"
        accentShadow="#D39410"
        compact
        actions={
          <TactileButton variant="orange" size="sm" icon={<Plus className="w-4 h-4" />} onClick={openNewExam}>
            Yeni sınaq variantı
          </TactileButton>
        }
      />

      {/* DİM 2026 Blueprint Card */}
      <DuoCard className="p-5 bg-gradient-to-r from-[#0EA5E9]/10 via-[#7C3AED]/8 to-[#EC4899]/10 border-[#1CB0F6]/35">
        <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
          <div className="flex items-center gap-2.5">
            <Sparkles className="w-5 h-5 text-[#FF8D22]" />
            <div>
              <h3 className="font-bold text-base">DİM 2026 Standart Formatı (95 test + 1 esse)</h3>
              <p className="text-xs text-[var(--muted)]">
                Test hissəsi 180 dəqiqə / 350 almaz · Esse ayrıca 30 dəqiqə / max 5 bal (yoxlanana qədər 0 göstərilmir!)
              </p>
            </div>
          </div>
          <Badge tone="blue">Baza qiymət: 350 almaz</Badge>
        </div>
        <div className="mb-4 rounded-xl bg-[var(--bg-surface)]/80 border border-[#FF8D22]/40 px-3.5 py-2 text-xs text-[var(--muted)]">
          <strong className="text-[#C45900] dark:text-[#FFA955]">Qeyd (Lokal App `PathExamCup` vs DİM 2026 Planı):</strong>{' '}
          Hazırkı mobil lokal rejimdə (<code>lib/data/mock/exam_ledger.dart</code>) bölmə sonu sınağı <strong>25 sual / 35 dəq / ilk 70, sonrakı 50 almaz</strong> kimi işləyir. Backend DİM 2026 kataloqunda mövzu sınağı <strong>15 sual / 20 dəq / 70 almaz</strong> (3-lü dəst 170) və ümumi sınaq <strong>95 sual / 180 dəq / 350 almaz</strong> olaraq planlaşdırılıb.
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-4 gap-3">
          <div className="rounded-2xl bg-[var(--bg-surface)] border-2 border-[#0EA5E9]/40 p-3.5">
            <div className="text-xs font-bold text-[#0EA5E9]">Məntiq</div>
            <div className="text-xl font-bold mt-0.5">50 sual</div>
            <div className="text-[11px] text-[var(--muted)]">5 açıq cavablı · 50 bal</div>
          </div>
          <div className="rounded-2xl bg-[var(--bg-surface)] border-2 border-[#7C3AED]/40 p-3.5">
            <div className="text-xs font-bold text-[#7C3AED]">İnformatika</div>
            <div className="text-xl font-bold mt-0.5">25 sual</div>
            <div className="text-[11px] text-[var(--muted)]">5 açıq cavablı · 25 bal</div>
          </div>
          <div className="rounded-2xl bg-[var(--bg-surface)] border-2 border-[#EC4899]/40 p-3.5">
            <div className="text-xs font-bold text-[#EC4899]">Xarici dil</div>
            <div className="text-xl font-bold mt-0.5">20 sual</div>
            <div className="text-[11px] text-[var(--muted)]">2 açıq + dinləmə · 20 bal</div>
          </div>
          <div className="rounded-2xl bg-[var(--bg-surface)] border-2 border-[#FFBE32]/60 p-3.5">
            <div className="text-xs font-bold text-[#D39410]">Esse mərhələsi</div>
            <div className="text-xl font-bold mt-0.5">1 yazı işi</div>
            <div className="text-[11px] text-[var(--muted)]">30 dəq · max 5 bal</div>
          </div>
        </div>
      </DuoCard>

      {/* Exam Products Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {state.examProducts.map((exam) => {
          const meta = TYPE_META[exam.type];
          const isReady = exam.readyQuestions >= exam.requiredQuestions;
          const tr = trackMap.get(exam.trackId);
          const poolCount = livePoolCounts.get(`${exam.trackId}__${exam.type}`) ?? 0;
          return (
            <DuoCard key={exam.id} className="p-5 flex flex-col justify-between gap-4">
              <div>
                <div className="flex items-start justify-between gap-3">
                  <div className="min-w-0">
                    <div className="flex items-center gap-2 flex-wrap">
                      <Badge tone={meta.tone}>{meta.label}</Badge>
                      {tr && <Badge tone="slate">{tr.name}</Badge>}
                      {exam.freeOnce && <Badge tone="green">1 dəfə pulsuz</Badge>}
                      {!exam.includesEssay && exam.type === 'GENERAL_MOCK' && (
                        <Badge tone="slate">Esse daxil deyil</Badge>
                      )}
                    </div>
                    <h4 className="font-bold text-base mt-2">{exam.title}</h4>
                    <p className="text-xs text-[var(--muted)] mt-0.5">{exam.subtitle}</p>
                  </div>

                  <div className="flex flex-col items-end gap-1.5 shrink-0">
                    <DuoSwitch
                      checked={exam.published}
                      onChange={(v) => onTogglePublished(exam.id, v)}
                      label={`${exam.title} satış statusu`}
                    />
                    <span className="text-[10px] font-bold text-[var(--muted)]">
                      {exam.published ? 'Satışda' : 'Bağlı'}
                    </span>
                  </div>
                </div>

                {/* Price & Meta */}
                <div className="mt-4 flex flex-wrap items-center gap-3">
                  <div className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-[#1CB0F6]/12 border border-[#1CB0F6]/30 text-sm font-bold text-[#0277BD] dark:text-[#5AD0FF]">
                    <img src="/assets/icons/diamond.svg" alt="almaz" className="w-4 h-4" />
                    {exam.priceDiamonds === 0 ? 'Pulsuz' : `${exam.priceDiamonds} almaz`}
                    {exam.originalPriceDiamonds && (
                      <span className="text-xs line-through text-[var(--muted)] ml-1">
                        {exam.originalPriceDiamonds}
                      </span>
                    )}
                  </div>
                  <span className="text-xs font-bold text-[var(--muted)] inline-flex items-center gap-1">
                    <Clock className="w-3.5 h-3.5" />
                    {exam.durationMinutes > 0 ? `${exam.durationMinutes} dəq` : 'Vaxtsız'}
                  </span>
                  <span className="text-xs font-bold text-[var(--muted)]">
                    • {exam.attemptsCount.toLocaleString()} cəhd
                  </span>
                  {exam.avgScorePct > 0 && (
                    <span className="text-xs font-bold text-[var(--muted)]">• Orta: {exam.avgScorePct}%</span>
                  )}
                </div>

                {/* Section Breakdown if General Mock / Diagnostic */}
                {exam.sections && (
                  <div className="mt-4 grid grid-cols-3 gap-2">
                    {exam.sections.map((sec) => {
                      const ok = sec.readyQuestions >= sec.totalQuestions;
                      return (
                        <div
                          key={sec.subjectId}
                          className={`rounded-xl border px-2.5 py-2 text-center ${
                            ok
                              ? 'bg-[var(--bg-elevated)] border-[var(--border)]'
                              : 'bg-[#FF4B4B]/8 border-[#FF4B4B]/30'
                          }`}
                        >
                          <div className="text-[11px] font-bold truncate">{sec.subjectName}</div>
                          <div className="text-xs font-bold mt-0.5">
                            {sec.readyQuestions}/{sec.totalQuestions}
                          </div>
                          {sec.openEndedCount > 0 && (
                            <div className="text-[10px] text-[var(--muted)]">
                              {sec.openEndedCount} açıq{sec.hasListening ? ' + dinləmə' : ''}
                            </div>
                          )}
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>

              {/* Readiness Bar */}
              <div className="pt-3 border-t-2 border-[var(--border)] space-y-1.5">
                <div className="flex flex-wrap items-center justify-between gap-2 text-xs font-bold">
                  <span className="inline-flex items-center gap-1">
                    {isReady ? (
                      <>
                        <CheckCircle2 className="w-3.5 h-3.5 text-[#58CC02]" />
                        Satışa hazırdır
                      </>
                    ) : (
                      <>
                        <AlertTriangle className="w-3.5 h-3.5 text-[#FF8D22]" />
                        <Lock className="w-3 h-3 text-[#FF8D22]" />
                        Suallar tamamlanmayıb
                      </>
                    )}
                    {poolCount > 0 && (
                      <span className="text-[11px] font-semibold text-[var(--muted)] ml-1">
                        (Bankda: {poolCount})
                      </span>
                    )}
                  </span>
                  <span className="text-[var(--muted)] inline-flex items-center gap-2.5">
                    <span>{exam.readyQuestions} / {exam.requiredQuestions} sual</span>
                    <button
                      type="button"
                      onClick={() => openEditExam(exam)}
                      className="text-[#0277BD] dark:text-[#5AD0FF] hover:underline inline-flex items-center gap-1 cursor-pointer"
                    >
                      <Pencil className="w-3 h-3" /> Redaktə
                    </button>
                    <button
                      type="button"
                      onClick={() => setDeleteTarget(exam)}
                      className="text-[#FF4B4B] hover:underline inline-flex items-center gap-1 cursor-pointer"
                    >
                      <Trash2 className="w-3 h-3" /> Sil
                    </button>
                  </span>
                </div>
                <ProgressBar
                  value={exam.readyQuestions}
                  max={exam.requiredQuestions}
                  color={isReady ? '#58CC02' : '#FF8D22'}
                  height={10}
                />
              </div>
            </DuoCard>
          );
        })}
      </div>

      {/* Create / Edit Exam Product Modal */}
      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingExamId ? 'Sınaq məhsulunu redaktə et' : 'Yeni sınaq məhsulu'}
        subtitle="Satışa açmaq üçün bütün sualların hazır olması yoxlanılır"
      >
        <form onSubmit={handleSave} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">İstiqamət</label>
              <select
                value={trackId}
                onChange={(e) => setTrackId(e.target.value)}
                className="duo-input"
              >
                {state.tracks.map((tr) => (
                  <option key={tr.id} value={tr.id}>{tr.name}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Növ</label>
              <select
                value={type}
                onChange={(e) => {
                  const next = e.target.value as ExamProductType;
                  setType(next);
                  if (!editingExamId) {
                    if (next === 'TOPIC_MOCK') { setQuestionCount(15); setDurationMinutes(20); setPriceDiamonds(70); }
                    if (next === 'TOPIC_BUNDLE_3') { setQuestionCount(45); setDurationMinutes(20); setPriceDiamonds(170); }
                    if (next === 'GENERAL_MOCK') { setQuestionCount(95); setDurationMinutes(180); setPriceDiamonds(350); }
                    if (next === 'CUSTOM_PRACTICE') { setQuestionCount(20); setDurationMinutes(0); setPriceDiamonds(50); }
                  }
                }}
                className="duo-input"
              >
                <option value="TOPIC_MOCK">Mövzu sınağı (15q · 70 almaz)</option>
                <option value="TOPIC_BUNDLE_3">Mövzu 3-lü dəst (45q · 170 almaz)</option>
                <option value="GENERAL_MOCK">Ümumi sınaq DİM 2026 (95q · 350 almaz)</option>
                <option value="CUSTOM_PRACTICE">Fərdi məşq (20q · 50/60 almaz)</option>
              </select>
            </div>
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Başlıq</label>
            <input
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="məs. Alqoritmlər · Variant 1"
              className="duo-input"
            />
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Alt başlıq</label>
            <input
              value={subtitle}
              onChange={(e) => setSubtitle(e.target.value)}
              placeholder="məs. 15 sual · 20 dəqiqə · Tam izahlar daxil"
              className="duo-input"
            />
          </div>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Sual sayı</label>
              <input type="number" min={1} value={questionCount} onChange={(e) => setQuestionCount(Number(e.target.value))} className="duo-input" />
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Hazır sual</label>
              <input type="number" min={0} max={questionCount} value={readyQuestions} onChange={(e) => setReadyQuestions(Number(e.target.value))} className="duo-input" />
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Müddət (dəq)</label>
              <input type="number" min={0} value={durationMinutes} onChange={(e) => setDurationMinutes(Number(e.target.value))} className="duo-input" />
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Almaz</label>
              <input type="number" min={0} value={priceDiamonds} onChange={(e) => setPriceDiamonds(Number(e.target.value))} className="duo-input" />
            </div>
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Köhnə qiymət (üstündən xətt, opsional)</label>
            <input
              type="number"
              min={0}
              value={originalPriceDiamonds}
              onChange={(e) => setOriginalPriceDiamonds(e.target.value)}
              placeholder="məs. 210"
              className="duo-input"
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <TactileButton variant="neutral" onClick={() => setModalOpen(false)}>Ləğv et</TactileButton>
            <TactileButton type="submit" variant="orange">{editingExamId ? 'Yadda saxla' : 'Qaralama yarat'}</TactileButton>
          </div>
        </form>
      </Modal>

      {/* Delete Confirmation Modal */}
      <Modal
        open={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        title={`"${deleteTarget?.title ?? ''}" silinsin?`}
        subtitle="Bu sınaq məhsulu kataloqdan silinəcək."
        maxWidthClass="max-w-md"
      >
        <div className="space-y-4">
          <p className="text-sm text-[var(--muted)]">
            Bu əməliyyat geri qaytarıla bilməz.
          </p>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setDeleteTarget(null)}>Ləğv et</TactileButton>
            <TactileButton
              variant="danger"
              icon={<Trash2 className="w-4 h-4" />}
              onClick={async () => {
                if (!deleteTarget) return;
                await onDeleteProduct(deleteTarget.id);
                setDeleteTarget(null);
              }}
            >
              Bəli, sil
            </TactileButton>
          </div>
        </div>
      </Modal>
    </div>
  );
};
