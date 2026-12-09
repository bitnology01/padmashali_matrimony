import React, { useState } from 'react';
import { apiClient } from '../services/apiClient';
import { useLanguage } from '../services/i18n';
import { useStore } from '../services/store';

export const PaymentPage: React.FC<{
  onToast: (msg: string) => void;
}> = ({ onToast }) => {
  const { tr } = useLanguage();
  const { subscription, payments } = useStore();
  const [downloadingId, setDownloadingId] = useState<number | null>(null);

  const isActive = subscription.status === 'ACTIVE';
  const progress = isActive
    ? Math.max(
        0.05,
        Math.min(
          1,
          1 - subscription.daysRemaining / Math.max(1, subscription.totalDays)
        )
      )
    : 0;

  const handleDownload = async (paymentId: number, receiptNumber: string) => {
    setDownloadingId(paymentId);
    try {
      const blob = await apiClient.downloadReceiptPdf(paymentId);
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `${receiptNumber}.pdf`;
      document.body.appendChild(a);
      a.click();
      a.remove();
      URL.revokeObjectURL(url);
      onToast(`Downloaded ${receiptNumber}.pdf`);
    } catch (e) {
      onToast(e instanceof Error ? e.message : 'Failed to download digital bill');
    } finally {
      setDownloadingId(null);
    }
  };

  return (
    <div style={{ maxWidth: 960, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: 18 }}>
      <h2 style={{ margin: 0, fontSize: 22, fontWeight: 700, color: '#0F172A' }}>
        {tr('Subscription')}
      </h2>

      {/* Subscription Card */}
      <div
        style={{
          padding: 18,
          background: '#E0F2FE',
          borderRadius: 20,
          display: 'flex',
          flexDirection: 'column',
          gap: 10,
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
          <div style={{ fontSize: 17, fontWeight: 700, color: '#0F172A' }}>
            {tr(subscription.planName || '6-Month Standard')}
          </div>
          <span
            style={{
              padding: '4px 12px',
              borderRadius: 14,
              background: isActive ? '#5CB85C' : '#EF4444',
              color: '#ffffff',
              fontSize: 12,
              fontWeight: 600,
            }}
          >
            {isActive ? tr('Active') : tr('Expired')}
          </span>
        </div>

        <div style={{ fontSize: 13, color: '#475569' }}>
          {subscription.daysRemaining > 0
            ? `${subscription.daysRemaining} ${tr('days remaining')}`
            : tr('Membership plan')}
        </div>

        <div style={{ height: 6, borderRadius: 999, background: '#ffffff', overflow: 'hidden' }}>
          <div
            style={{
              height: '100%',
              width: `${Math.round(progress * 100)}%`,
              background: '#0C4A6E',
              borderRadius: 999,
            }}
          />
        </div>

        <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 12, color: '#475569' }}>
          <span>{subscription.startDate}</span>
          <span>{subscription.expiryDate}</span>
        </div>
      </div>

      {/* Payment History */}
      <div style={{ marginTop: 4 }}>
        <h3 style={{ margin: '0 0 10px', fontSize: 16, fontWeight: 700, color: '#0F172A' }}>
          {tr('Payment history')}
        </h3>

        {payments.length === 0 ? (
          <div style={{ padding: '20px 0', color: '#64748B', fontSize: 13.5 }}>
            {tr('No payments recorded yet.')}
          </div>
        ) : (
          <div>
            {payments.map((p) => (
              <div
                key={p.id}
                style={{
                  padding: '14px 0',
                  borderBottom: '1px solid #E2E8F0',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  gap: 12,
                }}
              >
                <div>
                  <div style={{ fontSize: 15, fontWeight: 700, color: '#0F172A' }}>
                    ₹{p.amount.toFixed(2)} · {p.paymentMode}
                  </div>
                  <div style={{ fontSize: 12.5, color: '#64748B', marginTop: 2 }}>
                    {p.receiptNumber} · {p.paymentDate}
                  </div>
                  <div style={{ fontSize: 12, color: p.billGenerated ? '#16A34A' : '#D97706', marginTop: 3 }}>
                    {p.billGenerated
                      ? tr('Payment is completed. Digital bill is available.')
                      : tr('Payment is completed. Digital bill is not available.')}
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => handleDownload(p.id, p.receiptNumber)}
                  disabled={!p.billGenerated || downloadingId === p.id}
                  style={{
                    padding: '8px 16px',
                    borderRadius: 999,
                    border: 0,
                    background: '#F1F5F9',
                    color: p.billGenerated ? '#475569' : '#94A3B8',
                    fontSize: 12.5,
                    fontWeight: 600,
                    cursor: p.billGenerated ? 'pointer' : 'not-allowed',
                    whiteSpace: 'nowrap',
                  }}
                >
                  {downloadingId === p.id ? '...' : tr('View Bill')}
                </button>
              </div>
            ))}
          </div>
        )}

        <p style={{ marginTop: 14, fontSize: 12, color: '#64748B' }}>
          {tr('Payments are recorded offline by Admin. Digital bills are available above.')}
        </p>
      </div>
    </div>
  );
};
