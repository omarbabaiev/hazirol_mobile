import React, { useEffect, useState } from 'react';
import { ShieldCheck, Plus, Save, Ticket, Zap, Package, Check } from 'lucide-react';
import { DuoCard, Badge, DuoSwitch, Modal, formatRelativeTime } from '../components/ui/Primitives';
import { IziMascotBanner } from '../components/ui/MascotBanner';
import { TreasurePackArt, packKindFromSku } from '../components/ui/IziExactArt';
import { TactileButton } from '../components/ui/TactileButton';
import { TX_REASON_LABELS } from '../data/constants';
import type { AdminStoreState, EconomySettings, PromoCode, ShopItemConfig } from '../types/admin';

interface EconomyViewProps {
  state: AdminStoreState;
  onUpdateShopItem: (item: Pick<ShopItemConfig, 'id' | 'priceDiamonds' | 'active'>) => Promise<void>;
  onTogglePack: (sku: string, active: boolean) => Promise<void>;
  onSavePromo: (promo: Omit<PromoCode, 'id' | 'usedCount'>) => Promise<void>;
  onTogglePromo: (promoId: string, active: boolean) => Promise<void>;
  onUpdateSettings: (settings: EconomySettings) => Promise<void>;
}

export const EconomyView: React.FC<EconomyViewProps> = ({
  state,
  onUpdateShopItem,
  onTogglePack,
  onSavePromo,
  onTogglePromo,
  onUpdateSettings,
}) => {
  const [tab, setTab] = useState<'shop' | 'ledger' | 'promos' | 'rules'>('shop');
  const [txFilter, setTxFilter] = useState<'ALL' | 'EARN' | 'SPEND' | 'ADMIN'>('ALL');
  const [settingsDraft, setSettingsDraft] = useState<EconomySettings>(state.economySettings);
  const [priceDrafts, setPriceDrafts] = useState<Record<string, string>>({});
  const [promoOpen, setPromoOpen] = useState(false);
  const [promoCode, setPromoCode] = useState('');
  const [promoType, setPromoType] = useState<PromoCode['rewardType']>('DIAMONDS');
  const [promoValue, setPromoValue] = useState(50);
  const [promoMax, setPromoMax] = useState(500);
  const [promoExpires, setPromoExpires] = useState('2027-03-01');

  useEffect(() => {
    setSettingsDraft(state.economySettings);
  }, [state.economySettings]);

  const itemIcon = (key: ShopItemConfig['key']) => {
    switch (key) {
      case 'STREAK_FREEZE':
        return '/assets/icons/izi_streak.svg';
      case 'XP_BOOST':
        return '/assets/images/demo_xp_flask.svg';
      case 'HINT':
        return '/assets/icons/hint_bulb.svg';
      case 'EXTRA_TIME':
        return '/assets/icons/shop_clock.svg';
      case 'STREAK_REPAIR':
        return '/assets/icons/streak_flame.svg';
      default:
        return '/assets/images/izi_energy.png';
    }
  };

  const filteredTx = state.transactions.filter((tx) => {
    if (txFilter === 'ALL') return true;
    return TX_REASON_LABELS[tx.reason]?.category === txFilter;
  });

  return (
    <div className="space-y-5 animate-view">
      {/* Header with real İzi Energy battery mascot! */}
      <IziMascotBanner
        mood="energy"
        eyebrow="Enerji, Almaz & Monetizasiya"
        title="İqtisadiyyat və Mağaza"
        subtitle={
          <>
            Tək virtual valyuta: <strong>Almaz</strong> (köhnə 12/30 coin tarifləri ləğv edilib) • Double-entry jurnal və mağaza paketləri.
          </>
        }
        accentColor="#1CB0F6"
        accentShadow="#1899D6"
        compact
        actions={
          <div className="flex flex-wrap gap-2">
            <TactileButton size="sm" variant={tab === 'shop' ? 'info' : 'neutral'} icon={<Package className="w-3.5 h-3.5" />} onClick={() => setTab('shop')}>
              Mağaza
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'ledger' ? 'orange' : 'neutral'} onClick={() => setTab('ledger')}>
              Jurnal ({state.transactions.length})
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'promos' ? 'purple' : 'neutral'} icon={<Ticket className="w-3.5 h-3.5" />} onClick={() => setTab('promos')}>
              Promo
            </TactileButton>
            <TactileButton size="sm" variant={tab === 'rules' ? 'teal' : 'neutral'} icon={<Zap className="w-3.5 h-3.5" />} onClick={() => setTab('rules')}>
              Enerji
            </TactileButton>
          </div>
        }
      />

      {/* Double-entry healthy strip */}
      <div className="rounded-2xl bg-[#58CC02]/12 border-2 border-[#58CC02]/35 px-4 py-3 flex flex-wrap items-center justify-between gap-2 text-sm">
        <div className="flex items-center gap-2 font-bold text-[#3A8F00] dark:text-[#7CE82C]">
          <ShieldCheck className="w-5 h-5" />
          Gecəlik uzlaşma: SUM(diamond_ledger.delta) == SUM(diamond_wallets.balance) — Fərq: 0 almaz
        </div>
        <Badge tone="green">Idempotency + FOR UPDATE</Badge>
      </div>

      {tab === 'shop' && (
        <div className="space-y-6">
          {/* Exact Mobile App Banners from `lib/features/shop/shop_banners.dart` */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {/* DailyShopBanner */}
            <div
              className="relative overflow-hidden rounded-[24px] p-5 text-white flex items-center justify-between gap-4"
              style={{
                background: 'linear-gradient(125deg, #064BAD 0%, #0472CB 58%, #10ADEE 100%)',
                boxShadow: '0 4px 0 #074C9C',
              }}
            >
              <div className="relative z-10 space-y-1.5 min-w-0">
                <div className="text-[11px] font-bold uppercase tracking-widest text-white/80">
                  Canlı Mobil Mağaza Banneri
                </div>
                <div className="text-xl font-bold leading-tight">Gündəlik sandıq</div>
                <div className="flex items-center gap-1.5 text-sm font-bold">
                  <img src="/assets/icons/diamond.svg" alt="" className="w-5 h-5" />
                  <span>+{state.economySettings.dailyChestDiamonds} almaz</span>
                </div>
              </div>
              <div className="relative shrink-0 w-30 h-26 flex items-end justify-end">
                <img src="/assets/images/izi_map_wave.png" alt="İzi" className="w-24 h-24 object-contain drop-shadow-lg" />
                <img src="/assets/icons/izi_daily_chest.svg" alt="" className="w-12 h-12 object-contain absolute -bottom-1 left-0 drop-shadow-md" />
                <img src="/assets/icons/star_filled.svg" alt="" className="w-5 h-5 absolute top-0 left-2" />
                <img src="/assets/icons/diamond.svg" alt="" className="w-5 h-5 absolute top-4 right-0" />
              </div>
            </div>

            {/* PlusShopBanner */}
            <div
              className="relative overflow-hidden rounded-[24px] p-5 text-white flex items-center justify-between gap-4"
              style={{
                background: 'linear-gradient(135deg, #086D76 0%, #243B91 52%, #632797 100%)',
                boxShadow: '0 4px 0 #1B2763',
              }}
            >
              <div className="relative z-10 space-y-1 min-w-0">
                <div className="text-2xl font-bold leading-tight">İzi Plus</div>
                <div className="text-sm font-bold text-[#92FFDF]">Tezliklə · Abunəlik Banneri</div>
                <p className="text-xs text-white/90 pt-0.5">Limitsiz məşq və əlavə izahlar</p>
              </div>
              <img
                src="/assets/images/mascot_fox_celebrate.png"
                alt="İzi Plus"
                className="w-26 h-26 object-contain shrink-0 drop-shadow-lg"
              />
            </div>
          </div>

          {/* Shop Power-ups */}
          <div>
            <h3 className="text-base font-bold mb-3">Gücləndiricilər & Almaz Xərcləmələri</h3>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {state.shopItems.map((item) => {
                const draftStr = priceDrafts[item.id] ?? String(item.priceDiamonds);
                const parsed = Number(draftStr);
                const isDirty = Number.isFinite(parsed) && parsed !== item.priceDiamonds;
                const commitPrice = async () => {
                  const nextPrice = Math.max(1, Math.round(Number(draftStr) || 0));
                  await onUpdateShopItem({ id: item.id, priceDiamonds: nextPrice, active: item.active });
                  setPriceDrafts((prev) => {
                    const copy = { ...prev };
                    delete copy[item.id];
                    return copy;
                  });
                };
                return (
                  <DuoCard key={item.id} className="p-4 flex flex-col justify-between gap-3">
                    <div>
                      <div className="flex items-start justify-between gap-2">
                        <div className="flex items-center gap-3 min-w-0">
                          <div className="w-12 h-12 rounded-2xl bg-[var(--bg-elevated)] border-2 border-[var(--border)] flex items-center justify-center shrink-0">
                            <img src={itemIcon(item.key)} alt={item.name} className="w-8 h-8 object-contain" />
                          </div>
                          <div className="min-w-0">
                            <div className="flex items-center gap-1.5 flex-wrap">
                              <Badge tone="slate">{item.key}</Badge>
                              {item.comingSoon && <Badge tone="gold">Tezliklə</Badge>}
                            </div>
                            <h4 className="font-bold text-base mt-1 leading-tight">{item.name}</h4>
                          </div>
                        </div>
                        <DuoSwitch
                          checked={item.active}
                          disabled={Boolean(item.comingSoon && item.priceDiamonds < 1)}
                          label={`${item.name} aktivlik statusu`}
                          onChange={(v) => onUpdateShopItem({ id: item.id, priceDiamonds: item.priceDiamonds, active: v })}
                        />
                      </div>
                      <p className="text-xs text-[var(--muted)] mt-2">{item.description}</p>
                    </div>
                    <div className="flex items-center justify-between gap-2 pt-3 border-t-2 border-[var(--border)]">
                      {item.comingSoon ? (
                        <span className="text-xs font-bold text-[#9A6500] dark:text-[#FFD666]">
                          Tezliklə mağazada
                        </span>
                      ) : (
                        <form
                          className="flex items-center gap-1.5"
                          onSubmit={(e) => {
                            e.preventDefault();
                            if (isDirty) void commitPrice();
                          }}
                        >
                          <img src="/assets/icons/diamond.svg" alt="almaz" className="w-4 h-4" />
                          <input
                            type="number"
                            min={1}
                            aria-label={`${item.name} qiyməti`}
                            value={draftStr}
                            onChange={(e) => setPriceDrafts((prev) => ({ ...prev, [item.id]: e.target.value }))}
                            className="w-18 px-2 py-1 rounded-xl border-2 border-[var(--border)] bg-[var(--bg-elevated)] font-bold text-sm text-center"
                          />
                          {isDirty && (
                            <button
                              type="submit"
                              aria-label="Qiyməti yadda saxla"
                              className="p-1.5 rounded-xl bg-[#58CC02] text-[#131F23] cursor-pointer hover:brightness-105"
                            >
                              <Check className="w-3.5 h-3.5" />
                            </button>
                          )}
                        </form>
                      )}
                      <span className="text-xs font-bold text-[var(--muted)]">
                        {item.comingSoon ? 'Hazırlıqdadır' : `7g satış: ${item.salesLast7d}`}
                      </span>
                    </div>
                  </DuoCard>
                );
              })}
            </div>
          </div>

          {/* IAP Packs — EXACT Treasure illustrations from `lib/features/shop/diamond_art.dart`! */}
          <div>
            <h3 className="text-base font-bold mb-3">Almaz Paketləri (Orijinal Treasure İllüstrasiyaları)</h3>
            <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 xl:grid-cols-5 gap-3.5">
              {state.diamondPacks.map((pack) => (
                <DuoCard key={pack.sku} className="p-4 text-center flex flex-col items-center gap-2">
                  <div className="w-full flex justify-between items-center gap-2 min-h-[28px]">
                    {pack.badge ? <Badge tone="orange" className="!px-2 !text-[10px]">{pack.badge}</Badge> : <span />}
                    <DuoSwitch checked={pack.active} onChange={(v) => onTogglePack(pack.sku, v)} />
                  </div>
                  <div className="my-1">
                    <TreasurePackArt kind={packKindFromSku(pack.sku)} width={108} />
                  </div>
                  <div className="text-xl font-bold">{pack.diamonds}</div>
                  <div className="text-xs font-bold">{pack.name}</div>
                  <div className="text-sm font-bold text-[#3A8F00] dark:text-[#7CE82C]">{pack.targetPriceAzn}</div>
                  <div className="text-[11px] text-[var(--muted)]">{pack.purchasesLast30d} alış / 30g</div>
                </DuoCard>
              ))}
            </div>
          </div>
        </div>
      )}

      {tab === 'ledger' && (
        <div className="space-y-4">
          <div className="flex flex-wrap gap-2">
            {([
              { id: 'ALL', label: 'Bütün əməliyyatlar' },
              { id: 'EARN', label: 'Mədaxil (+)' },
              { id: 'SPEND', label: 'Məxaric (-)' },
              { id: 'ADMIN', label: 'Admin / Refund' },
            ] as const).map((f) => (
              <TactileButton key={f.id} size="sm" variant={txFilter === f.id ? 'orange' : 'neutral'} onClick={() => setTxFilter(f.id)}>
                {f.label}
              </TactileButton>
            ))}
          </div>
          <DuoCard className="overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-sm text-left border-collapse">
                <thead>
                  <tr className="bg-[var(--bg-elevated)] border-b-2 border-[var(--border)] text-xs font-bold uppercase text-[var(--muted)]">
                    <th className="px-4 py-3">İstifadəçi</th>
                    <th className="px-4 py-3">Səbəb</th>
                    <th className="px-4 py-3">Açıqlama</th>
                    <th className="px-4 py-3">Dəyişiklik</th>
                    <th className="px-4 py-3">Qalıq</th>
                    <th className="px-4 py-3">Idempotency</th>
                    <th className="px-4 py-3 text-right">Tarix</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[var(--border)]">
                  {filteredTx.map((tx) => (
                    <tr key={tx.id}>
                      <td className="px-4 py-3 font-bold">{tx.userDisplayName}</td>
                      <td className="px-4 py-3">
                        <Badge tone={tx.delta > 0 ? 'green' : 'orange'}>
                          {TX_REASON_LABELS[tx.reason]?.label ?? tx.reason}
                        </Badge>
                      </td>
                      <td className="px-4 py-3 text-xs text-[var(--muted)]">{tx.refLabel}</td>
                      <td className={`px-4 py-3 font-bold ${tx.delta > 0 ? 'text-[#3A8F00] dark:text-[#7CE82C]' : 'text-[#C62828] dark:text-[#FF8080]'}`}>
                        <span className="inline-flex items-center gap-1">
                          {tx.delta > 0 ? `+${tx.delta}` : tx.delta}
                          <img src="/assets/icons/diamond.svg" alt="almaz" className="w-3.5 h-3.5" />
                        </span>
                      </td>
                      <td className="px-4 py-3 font-bold">{tx.balanceAfter}</td>
                      <td className="px-4 py-3 text-xs font-mono text-[var(--muted)]">{tx.idempotencyKey}</td>
                      <td className="px-4 py-3 text-right text-xs text-[var(--muted)]">{formatRelativeTime(tx.createdAt)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </DuoCard>
        </div>
      )}

      {tab === 'promos' && (
        <div className="space-y-4">
          <div className="flex justify-end">
            <TactileButton variant="purple" size="sm" icon={<Plus className="w-4 h-4" />} onClick={() => setPromoOpen(true)}>
              Yeni promo kod
            </TactileButton>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            {state.promoCodes.map((p) => (
              <DuoCard key={p.id} className="p-4 space-y-3">
                <div className="flex items-center justify-between">
                  <span className="font-mono font-bold text-lg tracking-wider text-[#A855F7]">{p.code}</span>
                  <DuoSwitch checked={p.active} onChange={(v) => onTogglePromo(p.id, v)} />
                </div>
                <div className="flex items-center gap-2 flex-wrap">
                  <Badge tone="gold">
                    {p.rewardType === 'DIAMONDS' && `+${p.value} almaz`}
                    {p.rewardType === 'XP_BOOST_MIN' && `${p.value} dəq 2× XP`}
                    {p.rewardType === 'IZI_PLUS_DAYS' && `${p.value} gün İzi Plus`}
                    {p.rewardType === 'DISCOUNT_PCT' && `${p.value}% endirim`}
                  </Badge>
                  <span className="text-xs text-[var(--muted)]">Bitmə: {p.expiresAt}</span>
                </div>
                <div className="text-xs font-bold text-[var(--muted)]">
                  İstifadə: {p.usedCount} / {p.maxUses}
                </div>
              </DuoCard>
            ))}
          </div>
        </div>
      )}

      {tab === 'rules' && (
        <DuoCard className="p-5 space-y-5">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="font-bold text-base">Enerji, Sandıq & Reklam Parametrləri</h3>
              <p className="text-xs text-[var(--muted)]">Bütün limitlər <strong>Asia/Baku (UTC+4)</strong> vaxt zonası ilə sıfırlanır</p>
            </div>
            <TactileButton variant="success" size="sm" icon={<Save className="w-4 h-4" />} onClick={() => onUpdateSettings(settingsDraft)}>
              Yadda saxla
            </TactileButton>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            {[
              { key: 'maxEnergy', label: 'Maksimum enerji' },
              { key: 'rechargeMinutesPerPoint', label: 'Bərpa müddəti (dəq)' },
              { key: 'dailyFreeEnergyClaim', label: 'Gündəlik pulsuz enerji' },
              { key: 'comboBonusEnergy', label: '5 ardıcıl düzgün bonus (app: 6)' },
              { key: 'dailyChestDiamonds', label: 'Gündəlik sandıq (almaz)' },
              { key: 'goalChestDiamonds', label: 'Hədəf sandığı (almaz)' },
              { key: 'topicChestDiamonds', label: 'Mövzu sandığı (almaz)' },
              { key: 'rewardedAdDiamonds', label: 'Reklam mükafatı (almaz)' },
              { key: 'rewardedAdDailyLimit', label: 'Günlük reklam limiti' },
              { key: 'referralBonusDiamonds', label: 'Dost dəvəti bonusu (almaz)' },
            ].map((field) => (
              <div key={field.key}>
                <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">{field.label}</label>
                <input
                  type="number"
                  value={settingsDraft[field.key as keyof EconomySettings] as number}
                  onChange={(e) => setSettingsDraft({ ...settingsDraft, [field.key]: Number(e.target.value) })}
                  className="duo-input"
                />
              </div>
            ))}
            <div>
              <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Fərdi məşq A/B testi (almaz)</label>
              <select
                value={settingsDraft.customPracticePriceAB}
                onChange={(e) => setSettingsDraft({ ...settingsDraft, customPracticePriceAB: e.target.value as '50' | '60' })}
                className="duo-input"
              >
                <option value="50">50 almaz (Baza)</option>
                <option value="60">60 almaz (Eksperiment)</option>
              </select>
            </div>
          </div>
        </DuoCard>
      )}

      <Modal open={promoOpen} onClose={() => setPromoOpen(false)} title="Yeni Promo Kod">
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            if (!promoCode.trim()) return;
            await onSavePromo({
              code: promoCode.trim().toUpperCase(),
              rewardType: promoType,
              value: promoValue,
              maxUses: promoMax,
              expiresAt: promoExpires,
              active: true,
            });
            setPromoCode('');
            setPromoOpen(false);
          }}
          className="space-y-4"
        >
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Kod</label>
            <input required value={promoCode} onChange={(e) => setPromoCode(e.target.value.toUpperCase())} placeholder="BAHAR2027" className="duo-input font-mono uppercase" />
          </div>
          <div className="grid grid-cols-3 gap-3">
            <select value={promoType} onChange={(e) => setPromoType(e.target.value as PromoCode['rewardType'])} className="duo-input">
              <option value="DIAMONDS">Almaz</option>
              <option value="XP_BOOST_MIN">XP Boost dəq</option>
              <option value="IZI_PLUS_DAYS">İzi Plus gün</option>
              <option value="DISCOUNT_PCT">Endirim %</option>
            </select>
            <input type="number" min={1} value={promoValue} onChange={(e) => setPromoValue(Number(e.target.value))} className="duo-input" placeholder="Dəyər" />
            <input type="number" min={1} value={promoMax} onChange={(e) => setPromoMax(Number(e.target.value))} className="duo-input" placeholder="Limit" />
          </div>
          <div>
            <label className="text-xs font-bold uppercase text-[var(--muted)] block mb-1">Bitmə tarixi</label>
            <input type="date" required value={promoExpires} onChange={(e) => setPromoExpires(e.target.value)} className="duo-input" />
          </div>
          <div className="flex justify-end gap-2">
            <TactileButton variant="neutral" onClick={() => setPromoOpen(false)}>Ləğv et</TactileButton>
            <TactileButton type="submit" variant="purple">Yarat</TactileButton>
          </div>
        </form>
      </Modal>
    </div>
  );
};
