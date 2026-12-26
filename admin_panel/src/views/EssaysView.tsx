import React, { useEffect, useMemo, useState } from 'react';
import { CheckCircle2, Clock, Send, Shield, FileText } from 'lucide-react';
import { DuoCard, Badge, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import type { AdminStoreState, EssaySubmission } from '../types/admin';

interface EssaysViewProps {
  state: AdminStoreState;
  onGradeEssay: (
    essayId: string,
    payload: {
      score: number;
      rubricBreakdown: NonNullable<EssaySubmission['rubricBreakdown']>;
      feedback: string;
    },
  ) => Promise<void>;
}

const QUICK_SNIPPETS = [
  'Giriş və nəticə hissələri aydın qurulub.',
  'Arqumentləri real nümunələrlə gücləndirmək tövsiyə olunur.',
  'Minimum söz sayına diqqət yetirin.',
  'Üslub və orfoqrafiya səviyyəsi yüksəkdir.',
];

export const EssaysView: React.FC<EssaysViewProps> = ({ state, onGradeEssay }) => {
  const [filter, setFilter] = useState<'ALL' | 'PENDING_REVIEW' | 'GRADED'>('ALL');
  const firstEssay = state.essays[0];
  const [selectedId, setSelectedId] = useState<string>(firstEssay?.id ?? '');

  const [contentScore, setContentScore] = useState(firstEssay?.rubricBreakdown?.content ?? 1.5);
  const [structureScore, setStructureScore] = useState(firstEssay?.rubricBreakdown?.structure ?? 1.0);
  const [languageScore, setLanguageScore] = useState(firstEssay?.rubricBreakdown?.language ?? 1.0);
  const [feedback, setFeedback] = useState(firstEssay?.feedback ?? '');

  const list = useMemo(() => {
    return state.essays.filter((e) => {
      if (filter === 'PENDING_REVIEW') return e.status === 'PENDING_REVIEW' || e.status === 'IN_REVIEW';
      if (filter === 'GRADED') return e.status === 'GRADED';
      return true;
    });
  }, [state.essays, filter]);

  const selected = list.find((e) => e.id === selectedId) ?? list[0];

  const handleSelect = (essay: EssaySubmission) => {
    setSelectedId(essay.id);
    setContentScore(essay.rubricBreakdown?.content ?? 1.5);
    setStructureScore(essay.rubricBreakdown?.structure ?? 1.0);
    setLanguageScore(essay.rubricBreakdown?.language ?? 1.0);
    setFeedback(essay.feedback ?? '');
  };

  useEffect(() => {
    if (selected && selected.id !== selectedId) {
      setSelectedId(selected.id);
      setContentScore(selected.rubricBreakdown?.content ?? 1.5);
      setStructureScore(selected.rubricBreakdown?.structure ?? 1.0);
      setLanguageScore(selected.rubricBreakdown?.language ?? 1.0);
      setFeedback(selected.feedback ?? '');
    }
  }, [selected, selectedId]);

  const totalScore = Number((contentScore + structureScore + languageScore).toFixed(1));

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selected || !feedback.trim()) return;
    await onGradeEssay(selected.id, {
      score: totalScore,
      rubricBreakdown: {
        content: contentScore,
        structure: structureScore,
        language: languageScore,
      },
      feedback: feedback.trim(),
    });
  };

  return (
    <div className="space-y-5 animate-view">
      <IziMascotBanner
        mood="read"
        eyebrow="DİM 2026 · Yazı Mərhələsi"
        title="Esse Yoxlanışı"
        subtitle="Anonimləşdirilmiş qiymətləndirmə • Maksimum 5 bal • Yoxlanana qədər tələbədə “0” yox, “Yoxlanılır” görünür."
        accentColor="#F97316"
        accentShadow="#C2410C"
        compact
        actions={
          <div className="flex gap-2">
            {([
              { id: 'ALL', label: 'Hamısı' },
              { id: 'PENDING_REVIEW', label: 'Gözləyənlər' },
              { id: 'GRADED', label: 'Yoxlanılanlar' },
            ] as const).map((tab) => (
              <TactileButton
                key={tab.id}
                size="sm"
                variant={filter === tab.id ? 'orange' : 'neutral'}
                onClick={() => setFilter(tab.id)}
              >
                {tab.label}
              </TactileButton>
            ))}
          </div>
        }
      />

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        {/* Left: Queue */}
        <div className="lg:col-span-4 space-y-3">
          {list.map((essay) => {
            const active = selected?.id === essay.id;
            const pending = essay.status === 'PENDING_REVIEW' || essay.status === 'IN_REVIEW';
            return (
              <DuoCard
                key={essay.id}
                interactive
                onClick={() => handleSelect(essay)}
                className={`p-4 ${active ? 'border-[#FF8D22] ring-2 ring-[#FF8D22]/20' : ''}`}
              >
                <div className="flex items-center justify-between gap-2">
                  <span className="text-xs font-bold inline-flex items-center gap-1.5">
                    <Shield className="w-3.5 h-3.5 text-[#138C8C]" /> {essay.userCode}
                  </span>
                  {pending ? (
                    <Badge tone="orange">
                      <Clock className="w-3 h-3" /> Gözləyir
                    </Badge>
                  ) : (
                    <Badge tone="green">
                      <CheckCircle2 className="w-3 h-3" /> {essay.score}/5 bal
                    </Badge>
                  )}
                </div>
                <div className="text-sm font-bold mt-2 line-clamp-2">{essay.prompt}</div>
                <div className="flex items-center justify-between text-[11px] text-[var(--muted)] mt-2.5 font-semibold">
                  <span>{essay.wordCount} söz ({essay.minWords}–{essay.maxWords})</span>
                  <span>{formatRelativeTime(essay.submittedAt)}</span>
                </div>
              </DuoCard>
            );
          })}
        </div>

        {/* Right: Grading Workspace */}
        <div className="lg:col-span-8">
          {!selected ? (
            <DuoCard className="p-10 text-center text-sm text-[var(--muted)]">
              Qiymətləndirmək üçün sol siyahıdan esse seçin.
            </DuoCard>
          ) : (
            <DuoCard className="p-6 space-y-5">
              <div className="flex flex-wrap items-start justify-between gap-3 pb-4 border-b-2 border-[var(--border)]">
                <div>
                  <div className="flex items-center gap-2 flex-wrap">
                    <Badge tone="teal">Anonim kod: {selected.userCode}</Badge>
                    <Badge tone="slate">{selected.variantTitle}</Badge>
                    <Badge tone={selected.wordCount >= selected.minWords && selected.wordCount <= selected.maxWords ? 'green' : 'red'}>
                      {selected.wordCount} / {selected.minWords}–{selected.maxWords} söz
                    </Badge>
                  </div>
                  <h3 className="font-bold text-base mt-2.5">{selected.prompt}</h3>
                </div>
                <div className="text-right">
                  <div className="text-[11px] font-bold uppercase text-[var(--muted)]">
                    {selected.status === 'GRADED' && totalScore !== selected.score ? 'Yeni / Saxlanan bal' : 'Cari bal'}
                  </div>
                  <div className="text-3xl font-bold text-[#FF8D22]">
                    {selected.status === 'GRADED'
                      ? totalScore !== selected.score
                        ? `${totalScore} / 5 (${selected.score})`
                        : `${selected.score} / 5`
                      : `${totalScore} / 5`}
                  </div>
                </div>
              </div>

              {/* Student Essay Body */}
              <div className="rounded-2xl bg-[var(--bg-elevated)] border-2 border-[var(--border)] p-4 text-sm leading-relaxed whitespace-pre-line max-h-72 overflow-y-auto">
                <div className="flex items-center gap-1.5 text-xs font-bold text-[var(--muted)] uppercase mb-2">
                  <FileText className="w-3.5 h-3.5" /> Tələbənin mətni
                </div>
                {selected.answerText}
              </div>

              {/* Rubric Form */}
              <form onSubmit={handleSubmit} className="space-y-4">
                <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                  <div className="rounded-2xl border-2 border-[var(--border)] p-3.5">
                    <div className="flex items-center justify-between gap-2 text-xs font-bold mb-2">
                      <span>Məzmun & arqument</span>
                      <span className="text-[#0EA5E9] whitespace-nowrap shrink-0">{contentScore} / 2</span>
                    </div>
                    <input
                      type="range"
                      min={0}
                      max={2}
                      step={0.5}
                      value={contentScore}
                      onChange={(e) => setContentScore(Number(e.target.value))}
                      className="w-full accent-[#0EA5E9]"
                    />
                  </div>
                  <div className="rounded-2xl border-2 border-[var(--border)] p-3.5">
                    <div className="flex items-center justify-between gap-2 text-xs font-bold mb-2">
                      <span>Struktur & ardıcıllıq</span>
                      <span className="text-[#7C3AED] whitespace-nowrap shrink-0">{structureScore} / 1.5</span>
                    </div>
                    <input
                      type="range"
                      min={0}
                      max={1.5}
                      step={0.5}
                      value={structureScore}
                      onChange={(e) => setStructureScore(Number(e.target.value))}
                      className="w-full accent-[#7C3AED]"
                    />
                  </div>
                  <div className="rounded-2xl border-2 border-[var(--border)] p-3.5">
                    <div className="flex items-center justify-between gap-2 text-xs font-bold mb-2">
                      <span>Dil & üslub</span>
                      <span className="text-[#3A8F00] dark:text-[#7CE82C] whitespace-nowrap shrink-0">{languageScore} / 1.5</span>
                    </div>
                    <input
                      type="range"
                      min={0}
                      max={1.5}
                      step={0.5}
                      value={languageScore}
                      onChange={(e) => setLanguageScore(Number(e.target.value))}
                      className="w-full accent-[#58CC02]"
                    />
                  </div>
                </div>

                <div>
                  <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1.5">
                    Ekspert rəyi (tələbəyə göstəriləcək)
                  </label>
                  <div className="flex flex-wrap gap-1.5 mb-2">
                    {QUICK_SNIPPETS.map((snip) => (
                      <button
                        key={snip}
                        type="button"
                        onClick={() => setFeedback((prev) => (prev ? `${prev} ${snip}` : snip))}
                        className="text-[11px] font-bold px-2.5 py-1 rounded-full bg-[var(--bg-elevated)] border border-[var(--border)] hover:border-[#1CB0F6] cursor-pointer transition-colors"
                      >
                        + {snip}
                      </button>
                    ))}
                  </div>
                  <textarea
                    required
                    rows={3}
                    value={feedback}
                    onChange={(e) => setFeedback(e.target.value)}
                    placeholder="Ətraflı, motivasiyaedici rəy yazın..."
                    className="duo-input resize-none"
                  />
                </div>

                <div className="flex flex-wrap items-center justify-between gap-3 pt-2 border-t-2 border-[var(--border)]">
                  <span className="text-xs text-[var(--muted)]">
                    Təsdiqləndikdə mock <strong>ESSAY_REVIEWED</strong> push bildirişi tetiklənir.
                  </span>
                  <TactileButton type="submit" variant="success" icon={<Send className="w-4 h-4" />}>
                    Qiyməti təsdiqlə ({totalScore}/5)
                  </TactileButton>
                </div>
              </form>
            </DuoCard>
          )}
        </div>
      </div>
    </div>
  );
};
