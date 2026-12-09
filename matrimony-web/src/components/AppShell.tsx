import React, { useState } from 'react';
import {
  Bell,
  CreditCard,
  Globe,
  Info,
  LayoutGrid,
  LogOut,
  Menu,
  RefreshCw,
  User,
} from 'lucide-react';
import { useLanguage } from '../services/i18n';
import { useStore } from '../services/store';
import { ConfirmModal } from './Common';

export type NavTab =
  | 'dashboard'
  | 'profile'
  | 'payment'
  | 'info'
  | 'notifications'
  | 'privacy';

export const AppShell: React.FC<{
  activeTab: NavTab;
  onTabChange: (tab: NavTab) => void;
  onLogout: () => void;
  children: React.ReactNode;
}> = ({ activeTab, onTabChange, onLogout, children }) => {
  const { lang, setLang, tr } = useLanguage();
  const { currentUser, notifications, isLoading, loadAll } = useStore();
  const [confirmLogout, setConfirmLogout] = useState(false);
  const [drawerOpen, setDrawerOpen] = useState(false);

  const unreadCount = notifications.filter((n) => !n.isRead).length;
  const firstName = currentUser?.fullName?.split(' ')[0] || 'User';
  const locationText = [currentUser?.city, currentUser?.state, currentUser?.country]
    .filter((v) => v && v.trim().length > 0)
    .join(', ');

  const mainTabs: { id: NavTab; label: string; icon: React.ReactNode }[] = [
    { id: 'dashboard', label: tr('Dashboard'), icon: <LayoutGrid size={18} /> },
    { id: 'profile', label: tr('Your Profile'), icon: <User size={18} /> },
    { id: 'payment', label: tr('Payment'), icon: <CreditCard size={18} /> },
    { id: 'info', label: tr('Info'), icon: <Info size={18} /> },
  ];

  const handleNav = (tab: NavTab) => {
    onTabChange(tab);
    setDrawerOpen(false);
  };

  return (
    <div className="app-shell">
      <header
        className="topbar"
        style={{
          background: '#E0F2FE',
          borderBottom: '1px solid #BAE6FD',
          boxShadow: 'none',
        }}
      >
        <div
          className="topbar-inner"
          style={{ maxWidth: '100%', height: 56, padding: '0 14px' }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <button
              type="button"
              aria-label="Menu"
              onClick={() => setDrawerOpen(true)}
              style={{
                width: 36,
                height: 36,
                borderRadius: 10,
                border: 0,
                background: 'transparent',
                color: '#0C4A6E',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <Menu size={21} />
            </button>
            <span
              className="font-display"
              style={{ fontWeight: 700, fontSize: 18, color: '#0C4A6E' }}
            >
              Hi {firstName}
            </span>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <button
              type="button"
              title={tr('Refresh')}
              onClick={() => loadAll(currentUser?.role ?? 'BRIDE')}
              disabled={isLoading}
              style={{
                width: 36,
                height: 36,
                borderRadius: 10,
                border: 0,
                background: 'transparent',
                color: '#0C4A6E',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <RefreshCw size={19} className={isLoading ? 'spin' : undefined} />
            </button>

            <button
              type="button"
              title={tr('Notifications')}
              onClick={() => onTabChange('notifications')}
              style={{
                position: 'relative',
                width: 36,
                height: 36,
                borderRadius: 10,
                border: 0,
                background: activeTab === 'notifications' ? '#BAE6FD' : 'transparent',
                color: '#0C4A6E',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <Bell size={19} />
              {unreadCount > 0 && (
                <span
                  style={{
                    position: 'absolute',
                    top: 2,
                    right: 2,
                    background: '#DC2626',
                    color: '#fff',
                    fontSize: 10,
                    fontWeight: 700,
                    borderRadius: 999,
                    minWidth: 16,
                    height: 16,
                    padding: '0 4px',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                  }}
                >
                  {unreadCount}
                </span>
              )}
            </button>
          </div>
        </div>
      </header>

      {drawerOpen && (
        <div
          onClick={() => setDrawerOpen(false)}
          style={{
            position: 'fixed',
            inset: 0,
            zIndex: 60,
            background: 'rgba(15, 23, 42, 0.45)',
            display: 'flex',
          }}
        >
          <aside
            onClick={(e) => e.stopPropagation()}
            style={{
              width: 280,
              maxWidth: '82vw',
              height: '100%',
              background: '#ffffff',
              borderRadius: '0 20px 20px 0',
              display: 'flex',
              flexDirection: 'column',
              overflow: 'hidden',
              boxShadow: '8px 0 30px rgba(15, 23, 42, 0.18)',
            }}
          >
            <div
              style={{
                height: 108,
                background: 'linear-gradient(135deg, #0EA5E9 0%, #0284C7 100%)',
                flexShrink: 0,
              }}
            />

            <div
              style={{
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                padding: '0 16px 16px',
                marginTop: -38,
                borderBottom: '1px solid #F1F5F9',
              }}
            >
              <div
                style={{
                  width: 76,
                  height: 76,
                  borderRadius: '50%',
                  border: '3px solid #ffffff',
                  background: '#E0F2FE',
                  overflow: 'hidden',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  boxShadow: '0 4px 12px rgba(2, 132, 199, 0.2)',
                }}
              >
                {currentUser?.photos?.[currentUser?.primaryPhotoIndex ?? 0] || currentUser?.photos?.[0] ? (
                  <img
                    src={currentUser.photos[currentUser.primaryPhotoIndex ?? 0] || currentUser.photos[0]}
                    alt={currentUser.fullName}
                    style={{ width: '100%', height: '100%', objectFit: 'cover' }}
                  />
                ) : (
                  <User size={34} color="#0284C7" />
                )}
              </div>
              <div
                style={{
                  marginTop: 10,
                  fontWeight: 700,
                  fontSize: 15.5,
                  color: '#0F172A',
                  textAlign: 'center',
                }}
              >
                {currentUser?.fullName || 'Member'}
              </div>
              {locationText && (
                <div
                  style={{
                    marginTop: 2,
                    fontSize: 12,
                    color: '#64748B',
                    textAlign: 'center',
                  }}
                >
                  {locationText}
                </div>
              )}
            </div>

            <nav
              style={{
                flex: 1,
                padding: '12px 12px',
                display: 'flex',
                flexDirection: 'column',
                gap: 4,
              }}
            >
              {mainTabs.map((t) => {
                const active = activeTab === t.id;
                return (
                  <button
                    key={t.id}
                    type="button"
                    onClick={() => handleNav(t.id)}
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      gap: 12,
                      padding: '11px 14px',
                      borderRadius: 12,
                      border: 0,
                      cursor: 'pointer',
                      fontSize: 14.5,
                      fontWeight: active ? 700 : 500,
                      background: active ? '#BAE6FD' : 'transparent',
                      color: active ? '#0284C7' : '#334155',
                      textAlign: 'left',
                    }}
                  >
                    {t.icon}
                    <span>{t.label}</span>
                  </button>
                );
              })}
            </nav>

            <div
              style={{
                borderTop: '1px solid #F1F5F9',
                padding: '10px 12px 16px',
                display: 'flex',
                flexDirection: 'column',
                gap: 4,
              }}
            >
              <button
                type="button"
                onClick={() => setLang(lang === 'en' ? 'mr' : 'en')}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  padding: '10px 12px',
                  borderRadius: 10,
                  border: 0,
                  background: 'transparent',
                  cursor: 'pointer',
                  color: '#334155',
                  fontSize: 14,
                  fontWeight: 500,
                }}
              >
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: 12 }}>
                  <Globe size={18} color="#0284C7" />
                  <span>{tr('Language')}</span>
                </span>
                <span
                  style={{
                    background: '#E0F2FE',
                    color: '#0284C7',
                    fontSize: 12,
                    fontWeight: 700,
                    padding: '3px 10px',
                    borderRadius: 999,
                  }}
                >
                  {lang === 'en' ? 'English' : 'मराठी'}
                </span>
              </button>

              <button
                type="button"
                onClick={() => {
                  setDrawerOpen(false);
                  setConfirmLogout(true);
                }}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 12,
                  padding: '10px 12px',
                  borderRadius: 10,
                  border: 0,
                  background: 'transparent',
                  cursor: 'pointer',
                  color: '#DC2626',
                  fontSize: 14,
                  fontWeight: 600,
                }}
              >
                <LogOut size={18} />
                <span>{tr('Logout')}</span>
              </button>
            </div>
          </aside>
        </div>
      )}

      <main className="main-container">{children}</main>

      <nav className="mobile-bottom-nav">
        {mainTabs.map((t) => {
          const active = activeTab === t.id;
          return (
            <button
              key={t.id}
              type="button"
              onClick={() => onTabChange(t.id)}
              style={{
                flex: 1,
                background: 'none',
                border: 0,
                cursor: 'pointer',
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                gap: 3,
                padding: '4px 0',
                color: active ? '#0284C7' : '#64748B',
                fontSize: 11,
                fontWeight: active ? 700 : 500,
              }}
            >
              {t.icon}
              <span>{t.label}</span>
            </button>
          );
        })}
      </nav>

      <ConfirmModal
        open={confirmLogout}
        title="Confirm Logout"
        message="Are you sure you want to logout from your account?"
        confirmLabel="Logout"
        danger
        onConfirm={() => {
          setConfirmLogout(false);
          onLogout();
        }}
        onCancel={() => setConfirmLogout(false)}
      />
    </div>
  );
};
