import React, { useEffect, useState } from 'react';
import { Flag, MessageSquare, HelpCircle, Scale, CheckCircle2, ExternalLink, Plus, Send } from 'lucide-react';
import { DuoCard, Badge, DuoSwitch, Modal, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import {
  REPORT_REASON_LABELS,
  REPORT_STATUS_META,
  TICKET_CATEGORY_LABELS,
  TICKET_STATUS_META,
} from '../data/constants';
import type { AdminStoreState, FaqItem, LegalDocument, ReportStatus } from '../types/admin';

interface ReportsSupportViewProps {
  state: AdminStoreState;
  onUpdateReport: (reportId: string, status: ReportStatus, note?: string) => Promise<void>;
  onJumpToQuestion: (questionId: string) => void;
  onAnswerTicket: (ticketId: string, reply: string, close?: boolean) => Promise<void>;
  onSaveFaq: (faq: Partial<FaqItem> & Pick<FaqItem, 'category' | 'question' | 'answer'>) => Promise<void>;
  onToggleFaq: (faqId: string, published: boolean) => Promise<void>;
  onSaveLegal: (doc: LegalDocument) => Promise<void>;
}

export const ReportsSupportView: React.FC<ReportsSupportViewProps> = ({
  state,
  onUpdateReport,
  onJumpToQuestion,
  onAnswerTicket,
  onSaveFaq,
  onToggleFaq,
  onSaveLegal,
}) => {
  const [tab, setTab] = useState<'reports' | 'tickets' | 'faqs' | 'legal'>('reports');
  const [replyDrafts, setReplyDrafts] = useState<Record<string, string>>({});
  const [faqModalOpen, setFaqModalOpen] = useState(false);
  const [faqQ, setFaqQ] = useState('');
  const [faqA, setFaqA] = useState('');
  const [faqCat, setFaqCat] = useState('Ümumi');
  const [activeLegalType, setActiveLegalType] = useState<LegalDocument['type']>('privacy');
  const [legalDraft, setLegalDraft] = useState(state.legalDocs[0]?.content ?? '');

  const currentLegal = state.legalDocs.find((d) => d.type === activeLegalType) ?? state.legalDocs[0];

  useEffect(() => {
    if (currentLegal) setLegalDraft(currentLegal.content);
  }, [activeLegalType, currentLegal?.content]);

  return (
    <div className="space-y-5 animate-view">
      <IziMascotBanner
        mood="wink"
        eyebrow="Keyfiyyət & Dəstək"
        title="Şikayətlər, Dəstək & Hüquqi"
        subtitle="Sual keyfiyyətinə nəzarət, istifadəçi müraciətləri, FAQ və App Store / Google Play hüquqi sənədləri."
        accentColor="#FF4B4B"
        accentShadow="#CC3333"
        compact
        actions={
          <div className="flex flex-wrap gap-2">
            <TactileButton size="sm" variant={tab === 'reports' ? 'orange' : 'neutral'} icon={<Flag className="w-3.5 h-3.5" />} onClick={() => setTab('reports')}>
              Şikayətlər ({state.reports.filter((r) => r.status !== 'RESOLVED' && r.status !== 'DISMISSED').length})
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'tickets' ? 'info' : 'neutral'} icon={<MessageSquare className="w-3.5 h-3.5" />} onClick={() => setTab('tickets')}>
              Dəstək ({state.tickets.filter((t) => t.status === 'OPEN').length})
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'faqs' ? 'purple' : 'neutral'} icon={<HelpCircle className="w-3.5 h-3.5" />} onClick={() => setTab('faqs')}>
              FAQ
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'legal' ? 'teal' : 'neutral'} icon={<Scale className="w-3.5 h-3.5" />} onClick={() => setTab('legal')}>
              Hüquqi
            </TactileButton>
          </div>
        }
      />

      {tab === 'reports' && (
        <div className="space-y-3">
          {state.reports.map((rep) => (
            <DuoCard key={rep.id} className="p-5">
              <div className="flex flex-col md:flex-row md:items-start justify-between gap-4">
                <div className="min-w-0 space-y-1.5">
                  <div className="flex items-center gap-2 flex-wrap">
                    <span className="text-xs font-bold px-2 py-0.5 rounded-lg bg-[var(--bg-elevated)] border border-[var(--border)]">
                      {rep.questionId}
                    </span>
                    <Badge tone="red">{REPORT_REASON_LABELS[rep.reason] ?? rep.reason}</Badge>
                    <Badge tone={REPORT_STATUS_META[rep.status].tone}>
                      {REPORT_STATUS_META[rep.status].label}
                    </Badge>
                    <span className="text-xs text-[var(--muted)]">{rep.topicTitle}</span>
                  </div>
                  <div className="text-sm font-bold">{rep.questionPreview}</div>
                  <p className="text-xs text-[var(--muted)] bg-[var(--bg-elevated)] border border-[var(--border)] rounded-xl p-2.5">
                    <strong>{rep.reporterDisplayName}:</strong> “{rep.note}”
                  </p>
                  {rep.resolutionNote && (
                    <div className="text-xs font-semibold text-[#3A8F00] dark:text-[#7CE82C]">
                      ✓ Həll qeydi ({rep.resolvedBy}): {rep.resolutionNote}
                    </div>
                  )}
                </div>

                <div className="flex flex-col items-end gap-2 shrink-0">
                  <span className="text-[11px] font-semibold text-[var(--muted)]">{formatRelativeTime(rep.createdAt)}</span>
                  <div className="flex flex-wrap gap-2">
                    <TactileButton
                      size="sm"
                      variant="info"
                      icon={<ExternalLink className="w-3.5 h-3.5" />}
                      onClick={() => onJumpToQuestion(rep.questionId)}
                    >
                      Suala keç
                    </TactileButton>
                    {rep.status !== 'RESOLVED' && (
                      <TactileButton
                        size="sm"
                        variant="success"
                        icon={<CheckCircle2 className="w-3.5 h-3.5" />}
                        onClick={() => onUpdateReport(rep.id, 'RESOLVED', 'Sual yoxlanıldı və düzəldildi.')}
                      >
                        Həll olundu
                      </TactileButton>
                    )}
                    {rep.status === 'OPEN' && (
                      <TactileButton size="sm" variant="neutral" onClick={() => onUpdateReport(rep.id, 'DISMISSED', 'Səhv aşkarlanmadı.')}>
                        Rədd et
                      </TactileButton>
                    )}
                  </div>
                </div>
              </div>
            </DuoCard>
          ))}
        </div>
      )}

      {tab === 'tickets' && (
        <div className="space-y-4">
          {state.tickets.map((tik) => (
            <DuoCard key={tik.id} className="p-5 space-y-3">
              <div className="flex flex-wrap items-start justify-between gap-3">
                <div>
                  <div className="flex items-center gap-2 flex-wrap">
                    <Badge tone={TICKET_STATUS_META[tik.status].tone}>
                      {TICKET_STATUS_META[tik.status].label}
                    </Badge>
                    <Badge tone="blue">{TICKET_CATEGORY_LABELS[tik.category] ?? tik.category}</Badge>
                    <span className="text-xs font-bold">{tik.userDisplayName}</span>
                    <span className="text-xs text-[var(--muted)]">({tik.userEmail})</span>
                  </div>
                  <h4 className="font-bold text-base mt-1.5">{tik.subject}</h4>
                </div>
                <span className="text-xs text-[var(--muted)]">{formatRelativeTime(tik.createdAt)}</span>
              </div>

              <p className="text-sm bg-[var(--bg-elevated)] border border-[var(--border)] rounded-2xl p-3.5">
                {tik.message}
              </p>

              {tik.adminReply && (
                <div className="text-sm bg-[#58CC02]/10 border border-[#58CC02]/30 rounded-2xl p-3.5">
                  <div className="text-xs font-bold text-[#3A8F00] dark:text-[#7CE82C] mb-1">Admin cavabı:</div>
                  {tik.adminReply}
                </div>
              )}

              {tik.status !== 'CLOSED' && (
                <div className="flex flex-col sm:flex-row gap-2.5 pt-2">
                  <input
                    value={replyDrafts[tik.id] ?? ''}
                    onChange={(e) => setReplyDrafts((prev) => ({ ...prev, [tik.id]: e.target.value }))}
                    placeholder="Cavabınızı yazın..."
                    className="duo-input flex-1"
                  />
                  <TactileButton
                    size="sm"
                    variant="success"
                    icon={<Send className="w-3.5 h-3.5" />}
                    onClick={async () => {
                      const text = (replyDrafts[tik.id] ?? '').trim();
                      if (!text) return;
                      await onAnswerTicket(tik.id, text, true);
                      setReplyDrafts((prev) => ({ ...prev, [tik.id]: '' }));
                    }}
                  >
                    Cavabla & bağla
                  </TactileButton>
                </div>
              )}
            </DuoCard>
          ))}
        </div>
      )}

      {tab === 'faqs' && (
        <div className="space-y-4">
          <div className="flex justify-end">
            <TactileButton variant="purple" size="sm" icon={<Plus className="w-4 h-4" />} onClick={() => setFaqModalOpen(true)}>
              Yeni FAQ
            </TactileButton>
          </div>
          <div className="space-y-3">
            {state.faqs.map((f) => (
              <DuoCard key={f.id} className="p-4 flex items-start justify-between gap-4">
                <div>
                  <Badge tone="purple">{f.category}</Badge>
                  <div className="font-bold text-sm mt-1.5">{f.question}</div>
                  <p className="text-xs text-[var(--muted)] mt-1">{f.answer}</p>
                </div>
                <DuoSwitch checked={f.published} onChange={(v) => onToggleFaq(f.id, v)} />
              </DuoCard>
            ))}
          </div>
        </div>
      )}

      {tab === 'legal' && currentLegal && (
        <DuoCard className="p-5 space-y-4">
          <div className="flex flex-wrap gap-2">
            {state.legalDocs.map((doc) => (
              <TactileButton
                key={doc.type}
                size="sm"
                variant={activeLegalType === doc.type ? 'teal' : 'neutral'}
                onClick={() => {
                  setActiveLegalType(doc.type);
                  setLegalDraft(doc.content);
                }}
              >
                {doc.title} ({doc.version})
              </TactileButton>
            ))}
          </div>
          <div className="text-xs text-[var(--muted)]">
            API uyğunluğu: Mobil tətbiq <code>GET /api/v1/public/support/legal/PRIVACY</code> və <code>TERMS</code> (böyük hərflə) çağırır; <code>LICENSE</code> Flutter-də lokal açılır.
          </div>
          <textarea
            rows={7}
            value={legalDraft}
            onChange={(e) => setLegalDraft(e.target.value)}
            className="duo-input resize-none"
          />
          <div className="flex items-center justify-between">
            <span className="text-xs text-[var(--muted)]">
              Son yenilənmə: {formatRelativeTime(currentLegal.updatedAt)} • App Store / Play Store uyğunluğu üçün məcburidir
            </span>
            <TactileButton
              variant="success"
              onClick={() => onSaveLegal({ ...currentLegal, content: legalDraft })}
            >
              Sənədi yadda saxla
            </TactileButton>
          </div>
        </DuoCard>
      )}

      <Modal open={faqModalOpen} onClose={() => setFaqModalOpen(false)} title="Yeni FAQ əlavə et">
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            if (!faqQ.trim() || !faqA.trim()) return;
            await onSaveFaq({ category: faqCat, question: faqQ.trim(), answer: faqA.trim() });
            setFaqQ('');
            setFaqA('');
            setFaqModalOpen(false);
          }}
          className="space-y-4"
        >
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Kateqoriya</label>
            <input value={faqCat} onChange={(e) => setFaqCat(e.target.value)} className="duo-input" />
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Sual</label>
            <input required value={faqQ} onChange={(e) => setFaqQ(e.target.value)} className="duo-input" />
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Cavab</label>
            <textarea required rows={3} value={faqA} onChange={(e) => setFaqA(e.target.value)} className="duo-input resize-none" />
          </div>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setFaqModalOpen(false)}>Ləğv et</TactileButton>
            <TactileButton type="submit" variant="success">Əlavə et</TactileButton>
          </div>
        </form>
      </Modal>
    </div>
  );
};
