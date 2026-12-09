import React, { useState } from 'react';
import { CheckCircle2, FileText } from 'lucide-react';
import { apiClient } from '../services/apiClient';
import { useLanguage } from '../services/i18n';

export const ConsentPage: React.FC<{
  onAccepted: () => void;
  onLogout: () => void;
}> = ({ onAccepted, onLogout }) => {
  const { tr } = useLanguage();
  const [checked, setChecked] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleAccept = async () => {
    if (!checked || busy) return;
    setBusy(true);
    setError(null);
    try {
      await apiClient.acceptTerms();
      onAccepted();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to accept terms');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div
      className="sky-gradient-bg"
      style={{
        minHeight: '100vh',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        padding: 20,
      }}
    >
      <div className="card" style={{ maxWidth: 560, width: '100%', padding: 24 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 12 }}>
          <FileText size={24} color="#0284C7" />
          <h2 style={{ margin: 0, fontSize: 20, fontWeight: 700, color: '#0C4A6E' }}>
            {tr('Terms & Conditions')}
          </h2>
        </div>

        <div
          style={{
            background: '#F4FAFF',
            border: '1px solid #BAE6FD',
            borderRadius: 12,
            padding: 14,
            maxHeight: 280,
            overflowY: 'auto',
            fontSize: 13.5,
            lineHeight: 1.6,
            color: '#334155',
            marginBottom: 16,
          }}
        >
          <p style={{ marginTop: 0 }}>
            Welcome to <strong>Padmashali Matrimony</strong>. By accessing and using this platform, you agree to the following terms:
          </p>
          <ul style={{ paddingLeft: 18, margin: 0 }}>
            <li>All profile details and documents provided are accurate and genuine.</li>
            <li>Contact details and photos shared here are strictly for genuine matrimonial purposes.</li>
            <li>Misuse, harassment, or sharing member information with unauthorized third parties is prohibited.</li>
            <li>Membership fees paid are non-refundable and subject to platform guidelines.</li>
          </ul>
        </div>

        <label
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 10,
            fontSize: 14,
            fontWeight: 500,
            cursor: 'pointer',
            marginBottom: 16,
          }}
        >
          <input
            type="checkbox"
            checked={checked}
            onChange={(e) => setChecked(e.target.checked)}
            style={{ width: 18, height: 18 }}
          />
          <span>I have read and agree to the Terms & Conditions and Privacy Policy.</span>
        </label>

        {error && (
          <div style={{ color: '#DC2626', fontSize: 13, marginBottom: 12 }}>{error}</div>
        )}

        <div style={{ display: 'flex', justifyContent: 'space-between', gap: 10 }}>
          <button type="button" className="btn btn-outline" onClick={onLogout} disabled={busy}>
            {tr('Logout')}
          </button>
          <button
            type="button"
            className="btn btn-primary"
            disabled={!checked || busy}
            onClick={handleAccept}
          >
            <CheckCircle2 size={17} />
            <span>{busy ? '...' : tr('Continue')}</span>
          </button>
        </div>
      </div>
    </div>
  );
};
