import React, { useState } from 'react';
import { Eye, EyeOff, Lock, User } from 'lucide-react';
import { apiClient, ApiException } from '../services/apiClient';
import { useLanguage } from '../services/i18n';
import type { UserRole } from '../types/models';

export const LoginPage: React.FC<{
  onSuccess: (role: UserRole, requiresConsent: boolean) => void;
}> = ({ onSuccess }) => {
  const { lang, setLang, tr } = useLanguage();
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [showPass, setShowPass] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!username.trim() || !password.trim()) {
      setError(tr('Please enter both username and password.'));
      return;
    }
    setError(null);
    setLoading(true);
    try {
      const role = await apiClient.login(username.trim(), password);
      onSuccess(role, apiClient.requiresConsent);
    } catch (err) {
      if (err instanceof ApiException) {
        setError(err.message);
      } else {
        setError(tr('Unable to reach server. Check your network or server URL.'));
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div
      style={{
        minHeight: '100vh',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        padding: '20px 24px',
        background: 'linear-gradient(180deg, #F6F8FF 0%, #EAEFFF 50%, #D7DFFE 100%)',
      }}
    >
      <div style={{ maxWidth: 380, width: '100%', position: 'relative' }}>
        <div
          style={{
            position: 'absolute',
            top: 0,
            left: 0,
            right: 0,
            pointerEvents: 'none',
            display: 'flex',
            justifyContent: 'center',
          }}
        >
          <img
            src="/images/app_logo.png"
            alt="Padmashali Matrimony"
            style={{
              height: 290,
              objectFit: 'contain',
              opacity: 0.42,
              WebkitMaskImage:
                'linear-gradient(to bottom, black 0%, black 58%, transparent 100%)',
              maskImage:
                'linear-gradient(to bottom, black 0%, black 58%, transparent 100%)',
            }}
          />
        </div>

        <div
          style={{
            position: 'relative',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
          }}
        >
          <div style={{ width: '100%', display: 'flex', justifyContent: 'flex-end', marginBottom: 4 }}>
            <button
              type="button"
              className="btn btn-outline"
              style={{
                padding: '5px 10px',
                fontSize: 12,
                borderRadius: 999,
                background: 'rgba(255,255,255,0.85)',
                color: '#1B2778',
                borderColor: '#DCE3F4',
              }}
              onClick={() => setLang(lang === 'en' ? 'mr' : 'en')}
            >
              {lang === 'en' ? 'मराठी' : 'English'}
            </button>
          </div>

          <div style={{ height: 126 }} />

          <h1
            style={{
              margin: 0,
              fontSize: 25,
              fontWeight: 800,
              letterSpacing: -0.3,
              color: '#1B2778',
              textAlign: 'center',
            }}
          >
            {tr('Padmashali Matrimony')}
          </h1>
          <div
            style={{
              width: 68,
              height: 3,
              marginTop: 8,
              marginBottom: 26,
              borderRadius: 999,
              background:
                'linear-gradient(90deg, transparent 0%, #F59E0B 50%, transparent 100%)',
            }}
          />

          <div
            style={{
              width: '100%',
              padding: '24px 20px 22px',
              background: 'rgba(255, 255, 255, 0.94)',
              borderRadius: 24,
              border: '1px solid rgba(255, 255, 255, 0.8)',
              boxShadow: '0 14px 28px rgba(27, 39, 120, 0.12)',
            }}
          >
            <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <div style={{ position: 'relative' }}>
                <User
                  size={19}
                  color="#1B2778"
                  style={{ position: 'absolute', left: 14, top: '50%', transform: 'translateY(-50%)' }}
                />
                <input
                  type="text"
                  className="input-field"
                  style={{
                    paddingLeft: 42,
                    borderRadius: 14,
                    borderColor: '#DCE3F4',
                    background: '#FFFFFF',
                  }}
                  value={username}
                  onChange={(e) => setUsername(e.target.value)}
                  placeholder={tr('Phone Number')}
                  autoComplete="username"
                />
              </div>

              <div style={{ position: 'relative' }}>
                <Lock
                  size={19}
                  color="#1B2778"
                  style={{ position: 'absolute', left: 14, top: '50%', transform: 'translateY(-50%)' }}
                />
                <input
                  type={showPass ? 'text' : 'password'}
                  className="input-field"
                  style={{
                    paddingLeft: 42,
                    paddingRight: 42,
                    borderRadius: 14,
                    borderColor: '#DCE3F4',
                    background: '#FFFFFF',
                  }}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder={tr('DD-MM-YYYY')}
                  autoComplete="current-password"
                />
                <button
                  type="button"
                  onClick={() => setShowPass((v) => !v)}
                  style={{
                    position: 'absolute',
                    right: 10,
                    top: '50%',
                    transform: 'translateY(-50%)',
                    background: 'none',
                    border: 0,
                    cursor: 'pointer',
                    color: '#1B2778',
                    padding: 4,
                  }}
                >
                  {showPass ? <EyeOff size={19} /> : <Eye size={19} />}
                </button>
              </div>

              {error && (
                <div
                  style={{
                    padding: '10px 12px',
                    borderRadius: 10,
                    background: '#FEF2F2',
                    border: '1px solid #FECACA',
                    color: '#DC2626',
                    fontSize: 13,
                    fontWeight: 500,
                  }}
                >
                  {error}
                </div>
              )}

              <button
                type="submit"
                className="btn"
                disabled={loading}
                style={{
                  width: '100%',
                  padding: '13px 16px',
                  fontSize: 15,
                  fontWeight: 700,
                  borderRadius: 14,
                  background: '#1B2778',
                  color: '#FFFFFF',
                  marginTop: 4,
                }}
              >
                {loading ? '...' : tr('Continue')}
              </button>
            </form>

            <div
              style={{
                marginTop: 20,
                paddingTop: 14,
                borderTop: '1px dashed #CBD5E1',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: 8,
                fontSize: 12,
                color: '#64748B',
              }}
            >
              <img
                src="/images/bitnology_logo.png"
                alt="Bitnology"
                style={{ width: 18, height: 18, objectFit: 'contain' }}
              />
              <span>Made with Bitnology Solutions</span>
            </div>
          </div>

          <p
            style={{
              marginTop: 18,
              fontSize: 12.5,
              color: '#64748B',
              textAlign: 'center',
            }}
          >
            Need access? Contact support.
          </p>
        </div>
      </div>
    </div>
  );
};
