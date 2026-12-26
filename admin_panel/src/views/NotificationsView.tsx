import React, { useState } from 'react';
import { Bell, Image as ImageIcon, Plus, Send, Play, Smartphone } from 'lucide-react';
import { DuoCard, Badge, DuoSwitch, Modal, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TactileButton } from '../components/ui/TactileButton';
import { BANNER_DEEPLINK_WHITELIST, contrastRatio, onAccent } from '../data/constants';
import type { AdminStoreState, BannerDeepLink, MobileBanner } from '../types/admin';

interface NotificationsViewProps {
  state: AdminStoreState;
  onSaveBanner: (
    banner: Partial<MobileBanner> & Pick<MobileBanner, 'title' | 'subtitle' | 'ctaLabel' | 'linkType' | 'deepLink' | 'placement'>,
  ) => Promise<void>;
  onToggleBanner: (bannerId: string, enabled: boolean) => Promise<void>;
  onToggleCampaign: (campaignId: string, enabled: boolean) => Promise<void>;
  onTriggerCampaign: (campaignId: string) => Promise<void>;
  onSendCustomPush: (payload: { title: string; body: string; screen: string; audience: 'ALL' | 'IZI_PLUS' | 'STREAK_RISK' }) => Promise<void>;
}

export const NotificationsView: React.FC<NotificationsViewProps> = ({
  state,
  onSaveBanner,
  onToggleBanner,
  onToggleCampaign,
  onTriggerCampaign,
  onSendCustomPush,
}) => {
  const [tab, setTab] = useState<'banners' | 'campaigns' | 'custom'>('banners');
  const [bannerModalOpen, setBannerModalOpen] = useState(false);
  const [editingBannerId, setEditingBannerId] = useState<string | undefined>();

  const [bTitle, setBTitle] = useState('');
  const [bSub, setBSub] = useState('');
  const [bCta, setBCta] = useState('Aç');
  const [bLinkType, setBLinkType] = useState<MobileBanner['linkType']>('IN_APP');
  const [bLink, setBLink] = useState<BannerDeepLink>('mock-exam');
  const [bExternalUrl, setBExternalUrl] = useState('https://hazirol.az');
  const [bPlacement, setBPlacement] = useState<MobileBanner['placement']>('HOME_TOP');
  const [bColor, setBColor] = useState('#FF8D22');

  const [pushTitle, setPushTitle] = useState('Yeni DİM sınaq variantı açıldı!');
  const [pushBody, setPushBody] = useState('İzi ilə bu gün 5 suallıq məşqini et və hazırlığını yoxla.');
  const [pushScreen, setPushScreen] = useState<BannerDeepLink>('mock-exam');
  const [pushAudience, setPushAudience] = useState<'ALL' | 'IZI_PLUS' | 'STREAK_RISK'>('ALL');

  const openNewBanner = () => {
    setEditingBannerId(undefined);
    setBTitle('');
    setBSub('');
    setBCta('Aç');
    setBLinkType('IN_APP');
    setBLink('mock-exam');
    setBExternalUrl('https://hazirol.az');
    setBPlacement('HOME_TOP');
    setBColor('#FF8D22');
    setBannerModalOpen(true);
  };

  const openEditBanner = (b: MobileBanner) => {
    setEditingBannerId(b.id);
    setBTitle(b.title);
    setBSub(b.subtitle);
    setBCta(b.ctaLabel);
    setBLinkType(b.linkType);
    if (b.linkType === 'EXTERNAL') {
      setBExternalUrl(b.deepLink);
    } else {
      setBLink(b.deepLink as BannerDeepLink);
    }
    setBPlacement(b.placement);
    setBColor(b.accentColor);
    setBannerModalOpen(true);
  };

  const externalInvalid = bLinkType === 'EXTERNAL' && !/^https:\/\/.+/i.test(bExternalUrl.trim());
  const previewFg = onAccent(bColor);
  const previewContrast = contrastRatio(previewFg, bColor);

  const handleSaveBanner = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!bTitle.trim() || externalInvalid) return;
    await onSaveBanner({
      id: editingBannerId,
      title: bTitle.trim(),
      subtitle: bSub.trim() || 'Hazır Ol · İzi xüsusi təklifi',
      ctaLabel: bCta.trim() || 'Bax',
      linkType: bLinkType,
      deepLink: bLinkType === 'EXTERNAL' ? bExternalUrl.trim() : bLink,
      accentColor: bColor,
      placement: bPlacement,
      enabled: true,
    });
    setBannerModalOpen(false);
  };

  return (
    <div className="space-y-5 animate-view">
      <IziMascotBanner
        mood="wave"
        eyebrow="Push & In-App Kommunikasiya"
        title="Bildirişlər & Bannerlər"
        subtitle={
          <>
            Android: <code>hazirol_push_v2</code>, <code>daily_study_v2</code> • iOS: <code>izi_push</code>, <code>izi_reminder</code> • SSRF whitelist qoruması.
          </>
        }
        accentColor="#EC4899"
        accentShadow="#BE185D"
        compact
        actions={
          <div className="flex flex-wrap gap-2">
            <TactileButton size="sm" variant={tab === 'banners' ? 'orange' : 'neutral'} icon={<ImageIcon className="w-3.5 h-3.5" />} onClick={() => setTab('banners')}>
              Bannerlər ({state.banners.length})
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'campaigns' ? 'info' : 'neutral'} icon={<Bell className="w-3.5 h-3.5" />} onClick={() => setTab('campaigns')}>
              Kampaniyalar
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'custom' ? 'purple' : 'neutral'} icon={<Send className="w-3.5 h-3.5" />} onClick={() => setTab('custom')}>
              Xüsusi Push
            </TactileButton>
          </div>
        }
      />

      {tab === 'banners' && (
        <div className="space-y-4">
          <div className="flex justify-end">
            <TactileButton variant="orange" size="sm" icon={<Plus className="w-4 h-4" />} onClick={openNewBanner}>
              Yeni banner
            </TactileButton>
          </div>
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {state.banners.map((b) => {
              const ctr = b.impressions > 0 ? ((b.clicks / b.impressions) * 100).toFixed(1) : '0.0';
              const fg = onAccent(b.accentColor);
              const isDarkFg = fg === '#131F23';
              return (
                <DuoCard key={b.id} className="p-4 space-y-3">
                  {/* Live mini mobile banner preview with WCAG AA AppColors.onAccent */}
                  <div
                    className="rounded-2xl p-4 flex items-center justify-between gap-3"
                    style={{ backgroundColor: b.accentColor, color: fg }}
                  >
                    <div className="min-w-0">
                      <div className="font-bold text-sm">{b.title}</div>
                      <div className={`text-xs mt-0.5 ${isDarkFg ? 'opacity-85' : 'text-white/90'}`}>{b.subtitle}</div>
                    </div>
                    <span
                      className={`px-3 py-1.5 rounded-xl text-xs font-bold whitespace-nowrap shrink-0 ${
                        isDarkFg ? 'bg-black/15 text-[#131F23]' : 'bg-white/25 text-white'
                      }`}
                    >
                      {b.ctaLabel}
                    </span>
                  </div>
                  <div className="flex flex-wrap items-center justify-between gap-2 text-xs">
                    <div className="flex items-center gap-2 flex-wrap">
                      <Badge tone="slate">{b.placement}</Badge>
                      <Badge tone="blue">{b.linkType}: {b.deepLink}</Badge>
                      <span className="font-bold text-[var(--muted)]">CTR: {ctr}%</span>
                    </div>
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        onClick={() => openEditBanner(b)}
                        className="text-xs font-bold text-[#0277BD] dark:text-[#5AD0FF] hover:underline cursor-pointer"
                      >
                        Redaktə
                      </button>
                      <DuoSwitch checked={b.enabled} label={`${b.title} aktivlik`} onChange={(v) => onToggleBanner(b.id, v)} />
                    </div>
                  </div>
                </DuoCard>
              );
            })}
          </div>
        </div>
      )}

      {tab === 'campaigns' && (
        <div className="space-y-3">
          {state.campaigns.map((c) => (
            <DuoCard key={c.id} className="p-5 flex flex-col lg:flex-row lg:items-center justify-between gap-4">
              <div className="space-y-1.5 min-w-0">
                <div className="flex items-center gap-2 flex-wrap">
                  <h4 className="font-bold text-base">{c.name}</h4>
                  <Badge tone="blue">{c.channelId}</Badge>
                  <Badge tone="purple">{c.iosCategory}</Badge>
                </div>
                <div className="text-sm font-semibold">{c.titleTemplate}</div>
                <div className="text-xs text-[var(--muted)]">{c.bodyTemplate}</div>
                <div className="text-xs font-semibold text-[var(--muted)] flex flex-wrap gap-3 pt-1">
                  <span>🕒 {c.scheduleBaku}</span>
                  <span>• {c.sentCount.toLocaleString()} göndəriş</span>
                  <span>• Açılma: {c.openRatePct}%</span>
                  {c.lastRunAt && <span>• Son: {formatRelativeTime(c.lastRunAt)}</span>}
                </div>
              </div>
              <div className="flex items-center gap-3 shrink-0">
                <TactileButton
                  size="sm"
                  variant="success"
                  icon={<Play className="w-3.5 h-3.5" />}
                  onClick={() => onTriggerCampaign(c.id)}
                >
                  Mock göndər
                </TactileButton>
                <DuoSwitch checked={c.enabled} onChange={(v) => onToggleCampaign(c.id, v)} />
              </div>
            </DuoCard>
          ))}
        </div>
      )}

      {tab === 'custom' && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
          <DuoCard className="p-5 lg:col-span-7 space-y-4">
            <h3 className="font-bold text-base">Xüsusi Push Bildirişi (Mock)</h3>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Hədəf auditoriya</label>
              <select value={pushAudience} onChange={(e) => setPushAudience(e.target.value as 'ALL' | 'IZI_PLUS' | 'STREAK_RISK')} className="duo-input">
                <option value="ALL">Bütün aktiv istifadəçilər (~4,820)</option>
                <option value="IZI_PLUS">Yalnız İzi Plus abunəçiləri (~418)</option>
                <option value="STREAK_RISK">Seriyası təhlükədə olanlar (~1,120)</option>
              </select>
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Deep Link Ekranı (Whitelist)</label>
              <select value={pushScreen} onChange={(e) => setPushScreen(e.target.value as BannerDeepLink)} className="duo-input">
                {BANNER_DEEPLINK_WHITELIST.map((d) => (
                  <option key={d.value} value={d.value}>{d.label}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Başlıq</label>
              <input value={pushTitle} onChange={(e) => setPushTitle(e.target.value)} className="duo-input" />
            </div>
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Mətn</label>
              <textarea rows={3} value={pushBody} onChange={(e) => setPushBody(e.target.value)} className="duo-input resize-none" />
            </div>
            <div className="flex justify-end">
              <TactileButton
                variant="purple"
                disabled={!pushTitle.trim() || !pushBody.trim()}
                icon={<Send className="w-4 h-4" />}
                onClick={() => onSendCustomPush({ title: pushTitle.trim(), body: pushBody.trim(), screen: pushScreen, audience: pushAudience })}
              >
                Mock push göndər
              </TactileButton>
            </div>
          </DuoCard>

          <DuoCard className="p-5 lg:col-span-5 flex flex-col justify-center items-center bg-gradient-to-b from-[#131F23] to-[#1F2933] text-white border-[#34434B]">
            <div className="flex items-center gap-1.5 text-xs font-bold text-[#91A1AB] mb-4">
              <Smartphone className="w-4 h-4" /> Canlı iOS / Android Önizləmə
            </div>
            <div className="w-full max-w-xs rounded-3xl bg-white/12 backdrop-blur-md border border-white/15 p-3.5 shadow-xl space-y-2">
              <div className="flex items-center gap-2.5">
                <img src="/assets/images/izi_notif_avatar.png" alt="İzi" className="w-9 h-9 rounded-xl object-cover shrink-0" />
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between text-[11px] text-white/70 font-semibold">
                    <span>Hazır Ol · İzi</span>
                    <span>indicə</span>
                  </div>
                  <div className="font-bold text-sm truncate">{pushTitle || 'Başlıq'}</div>
                </div>
              </div>
              <p className="text-xs text-white/90 leading-snug">{pushBody || 'Bildiriş mətni burada görünəcək...'}</p>
              <img
                src="/assets/images/izi_notif_banner.png"
                alt="İzi bildiriş banneri"
                className="w-full h-24 object-cover rounded-2xl border border-white/15"
              />
              <div className="flex gap-2 pt-1 flex-wrap">
                <span className="text-[10px] font-bold px-2.5 py-1 rounded-full bg-white/15">Məşqə başla</span>
                <span className="text-[10px] font-bold px-2.5 py-1 rounded-full bg-white/10">Sonra xatırlat (iOS) / Sonra (Android)</span>
              </div>
            </div>
          </DuoCard>
        </div>
      )}

      <Modal open={bannerModalOpen} onClose={() => setBannerModalOpen(false)} title={editingBannerId ? 'Banneri redaktə et' : 'Yeni In-App / Xarici Banner'}>
        <form onSubmit={handleSaveBanner} className="space-y-4">
          <div
            className="rounded-2xl p-4 flex items-center justify-between gap-3"
            style={{ backgroundColor: bColor, color: previewFg }}
          >
            <div>
              <div className="font-bold text-sm">{bTitle || 'Banner başlığı'}</div>
              <div className="text-xs opacity-85">{bSub || 'Qısa təsvir'}</div>
            </div>
            <span
              className={`px-3 py-1.5 rounded-xl text-xs font-bold ${
                previewFg === '#131F23' ? 'bg-black/15 text-[#131F23]' : 'bg-white/25 text-white'
              }`}
            >
              {bCta || 'Aç'}
            </span>
          </div>
          <div className="text-[11px] font-bold text-[var(--muted)]">
            WCAG kontrast nisbəti: {previewContrast.toFixed(2)}:1 ({previewFg === '#131F23' ? 'Tünd mətn' : 'Ağ mətn'} · avtomatik `AppColors.onAccent`)
          </div>
          <input required value={bTitle} onChange={(e) => setBTitle(e.target.value)} placeholder="Başlıq" className="duo-input" />
          <input value={bSub} onChange={(e) => setBSub(e.target.value)} placeholder="Alt başlıq" className="duo-input" />
          <div className="grid grid-cols-2 gap-3">
            <input value={bCta} onChange={(e) => setBCta(e.target.value)} placeholder="CTA düymə mətni" className="duo-input" />
            <input type="color" value={bColor} onChange={(e) => setBColor(e.target.value)} aria-label="Banner fon rəngi" className="w-full h-10 rounded-xl border-2 border-[var(--border)] cursor-pointer" />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <select value={bPlacement} onChange={(e) => setBPlacement(e.target.value as MobileBanner['placement'])} className="duo-input" aria-label="Banner yeri">
              <option value="HOME_TOP">Ana səhifə (HOME_TOP)</option>
              <option value="SHOP_TOP">Mağaza (SHOP_TOP)</option>
              <option value="EXAMS_TOP">Sınaqlar (EXAMS_TOP)</option>
            </select>
            <select value={bLinkType} onChange={(e) => setBLinkType(e.target.value as MobileBanner['linkType'])} className="duo-input" aria-label="Link növü">
              <option value="IN_APP">Tətbiq daxili (IN_APP)</option>
              <option value="EXTERNAL">Xarici URL (https://)</option>
            </select>
          </div>
          {bLinkType === 'IN_APP' ? (
            <select value={bLink} onChange={(e) => setBLink(e.target.value as BannerDeepLink)} className="duo-input" aria-label="Deep link ekranı">
              {BANNER_DEEPLINK_WHITELIST.map((d) => (
                <option key={d.value} value={d.value}>{d.label}</option>
              ))}
            </select>
          ) : (
            <div>
              <input
                value={bExternalUrl}
                onChange={(e) => setBExternalUrl(e.target.value)}
                placeholder="https://hazirol.az/..."
                className="duo-input"
              />
              {externalInvalid && (
                <p className="text-xs font-bold text-[#C62828] dark:text-[#FF8080] mt-1">
                  SSRF qoruması: yalnız https:// ünvanları qəbul edilir.
                </p>
              )}
            </div>
          )}
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setBannerModalOpen(false)}>Ləğv et</TactileButton>
            <TactileButton type="submit" variant="orange" disabled={!bTitle.trim() || externalInvalid}>
              {editingBannerId ? 'Yadda saxla' : 'Banner yarat'}
            </TactileButton>
          </div>
        </form>
      </Modal>
    </div>
  );
};
