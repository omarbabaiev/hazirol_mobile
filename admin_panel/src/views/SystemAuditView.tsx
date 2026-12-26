import React, { useState } from 'react';
import { ShieldCheck, AlertTriangle, Code2, RotateCcw, FileCode, Lock } from 'lucide-react';
import { DuoCard, Badge, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import { FRAUD_SEVERITY_META, FRAUD_STATUS_META, FRAUD_TYPE_LABELS, API_CONTRACT_ENDPOINTS } from '../data/constants';
import type { AdminStoreState, FraudSignal } from '../types/admin';

interface SystemAuditViewProps {
  state: AdminStoreState;
  onUpdateFraud: (signalId: string, status: FraudSignal['status']) => Promise<void>;
  onResetMock: () => void;
}

export const SystemAuditView: React.FC<SystemAuditViewProps> = ({
  state,
  onUpdateFraud,
  onResetMock,
}) => {
  const [tab, setTab] = useState<'contract' | 'audit' | 'fraud'>('contract');

  return (
    <div className="space-y-5 animate-view">
      <IziMascotBanner
        mood="sleep"
        eyebrow="Sistem & Backend Təhvili"
        title="Audit & API Kontraktı"
        subtitle="Backend komandasına təhvil vermək üçün hazır endpoint xəritəsi, canlı audit jurnalı və anti-cheat siqnalları."
        accentColor="#138C8C"
        accentShadow="#096B6B"
        compact
        actions={
          <div className="flex flex-wrap gap-2">
            <TactileButton size="sm" variant={tab === 'contract' ? 'info' : 'neutral'} icon={<Code2 className="w-3.5 h-3.5" />} onClick={() => setTab('contract')}>
              Backend Kontraktı
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'audit' ? 'orange' : 'neutral'} icon={<ShieldCheck className="w-3.5 h-3.5" />} onClick={() => setTab('audit')}>
              Audit Log ({state.auditLogs.length})
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'fraud' ? 'danger' : 'neutral'} icon={<AlertTriangle className="w-3.5 h-3.5" />} onClick={() => setTab('fraud')}>
              Fraud ({state.fraudSignals.filter((f) => f.status !== 'CLEARED').length})
            </TactileButton>
          </div>
        }
      />

      {tab === 'contract' && (
        <div className="space-y-4">
          <DuoCard className="p-5 bg-gradient-to-r from-[#1CB0F6]/12 to-[#138C8C]/10 border-[#1CB0F6]/40">
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
              <div className="space-y-1">
                <div className="flex items-center gap-2 font-bold text-base">
                  <FileCode className="w-5 h-5 text-[#1CB0F6]" />
                  Backend İnteqrasiya Nöqtəsi (Mock Rejim → Real API)
                </div>
                <p className="text-xs text-[var(--muted)] max-w-2xl">
                  Bütün UI komponentləri yalnız <code>src/services/apiContract.ts</code> interfeysi ilə danışır. Backend hazır olduqda{' '}
                  <code>src/services/httpAdminApi.stub.ts</code> doldurulur və <code>src/services/index.ts</code>-də tək sətir dəyişdirilir.
                  Bütün tiplər: <code>src/types/admin.ts</code>.
                </p>
              </div>
              <TactileButton
                size="sm"
                variant="danger"
                icon={<RotateCcw className="w-3.5 h-3.5" />}
                onClick={onResetMock}
              >
                Mock datanı sıfırla
              </TactileButton>
            </div>
          </DuoCard>

          <DuoCard className="p-4 flex flex-wrap gap-3 items-center text-xs font-bold">
            <span className="inline-flex items-center gap-1.5 text-[#096B6B] dark:text-[#5EEAD4]">
              <Lock className="w-4 h-4" /> Təhlükəsizlik tələbləri:
            </span>
            <Badge tone="green">Məcburi MFA (TOTP/Passkey)</Badge>
            <Badge tone="blue">RBAC (5 rol)</Badge>
            <Badge tone="orange">Idempotency-Key</Badge>
            <Badge tone="purple">Immutable admin_audit_log</Badge>
            <Badge tone="teal">IP Allowlist (opsional)</Badge>
          </DuoCard>

          <DuoCard className="overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-sm text-left border-collapse">
                <thead>
                  <tr className="bg-[var(--bg-elevated)] border-b-2 border-[var(--border)] text-xs font-bold uppercase text-[var(--muted)]">
                    <th className="px-4 py-3">Modul</th>
                    <th className="px-3 py-3">Metod</th>
                    <th className="px-4 py-3">Endpoint (Greenfield / Legacy)</th>
                    <th className="px-3 py-3">Status</th>
                    <th className="px-4 py-3">Qeyd</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[var(--border)]">
                  {API_CONTRACT_ENDPOINTS.map((ep, idx) => (
                    <tr key={idx} className="hover:bg-[var(--bg-elevated)]/50">
                      <td className="px-4 py-3 font-bold whitespace-nowrap">{ep.module}</td>
                      <td className="px-3 py-3 whitespace-nowrap">
                        <Badge tone={ep.method === 'GET' ? 'green' : ep.method === 'POST' ? 'blue' : 'orange'}>
                          {ep.method}
                        </Badge>
                      </td>
                      <td className="px-4 py-3">
                        <div className="font-mono text-xs font-semibold text-[var(--ink)]">{ep.greenfieldPath}</div>
                        {ep.legacySwaggerPath && (
                          <div className="font-mono text-[11px] text-[var(--muted)] mt-0.5">
                            Legacy: {ep.legacySwaggerPath}
                          </div>
                        )}
                      </td>
                      <td className="px-3 py-3 whitespace-nowrap">
                        <Badge
                          tone={
                            ep.status === 'READY_IN_SPEC'
                              ? 'green'
                              : ep.status === 'EXTEND_LEGACY'
                              ? 'gold'
                              : 'purple'
                          }
                        >
                          {ep.status === 'READY_IN_SPEC' ? 'Hazırdır' : ep.status === 'EXTEND_LEGACY' ? 'Genişləndir' : 'Yeni'}
                        </Badge>
                      </td>
                      <td className="px-4 py-3 text-xs text-[var(--muted)] max-w-xs">{ep.notes}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </DuoCard>
        </div>
      )}

      {tab === 'audit' && (
        <DuoCard className="overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left border-collapse">
              <thead>
                <tr className="bg-[var(--bg-elevated)] border-b-2 border-[var(--border)] text-xs font-bold uppercase text-[var(--muted)]">
                  <th className="px-4 py-3">Əməliyyat</th>
                  <th className="px-4 py-3">Admin</th>
                  <th className="px-4 py-3">Obyekt</th>
                  <th className="px-4 py-3">Xülasə</th>
                  <th className="px-4 py-3">IP (Maskalanmış)</th>
                  <th className="px-4 py-3 text-right">Tarix</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[var(--border)]">
                {state.auditLogs.map((log) => (
                  <tr key={log.id}>
                    <td className="px-4 py-3"><Badge tone="slate">{log.action}</Badge></td>
                    <td className="px-4 py-3">
                      <div className="font-bold text-xs">{log.actorName}</div>
                      <div className="text-[11px] text-[var(--muted)]">{log.actorRole}</div>
                    </td>
                    <td className="px-4 py-3 font-mono text-xs text-[var(--muted)]">{log.entityType}:{log.entityId}</td>
                    <td className="px-4 py-3 text-xs">{log.summary}</td>
                    <td className="px-4 py-3 font-mono text-xs text-[var(--muted)]">{log.ipMasked}</td>
                    <td className="px-4 py-3 text-right text-xs text-[var(--muted)]">{formatRelativeTime(log.createdAt)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </DuoCard>
      )}

      {tab === 'fraud' && (
        <div className="space-y-3">
          {state.fraudSignals.map((sig) => {
            const sev = FRAUD_SEVERITY_META[sig.severity];
            const st = FRAUD_STATUS_META[sig.status];
            return (
              <DuoCard key={sig.id} className="p-4 flex flex-wrap items-center justify-between gap-4">
                <div className="space-y-1">
                  <div className="flex items-center gap-2 flex-wrap">
                    <Badge tone={sev.tone}>{sev.label}</Badge>
                    <Badge tone="blue">{FRAUD_TYPE_LABELS[sig.type] ?? sig.type}</Badge>
                    <span className="font-bold text-sm">{sig.userDisplayName}</span>
                    <Badge tone={st.tone}>{st.label}</Badge>
                  </div>
                  <p className="text-xs text-[var(--muted)]">{sig.detail}</p>
                </div>
                <div className="flex gap-2">
                  {sig.status !== 'SHADOW_FLAGGED' && (
                    <TactileButton size="sm" variant="purple" onClick={() => onUpdateFraud(sig.id, 'SHADOW_FLAGGED')}>
                      Shadow-flag
                    </TactileButton>
                  )}
                  {sig.status !== 'CLEARED' && (
                    <TactileButton size="sm" variant="success" onClick={() => onUpdateFraud(sig.id, 'CLEARED')}>
                      Təmizlə
                    </TactileButton>
                  )}
                </div>
              </DuoCard>
            );
          })}
        </div>
      )}
    </div>
  );
};
