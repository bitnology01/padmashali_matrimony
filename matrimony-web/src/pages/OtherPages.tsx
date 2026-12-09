import React from 'react';
import {
  Bell,
  CheckCheck,
  ExternalLink,
  Mail,
  MapPin,
  Phone,
  Shield,
} from 'lucide-react';
import { useLanguage } from '../services/i18n';
import { useStore } from '../services/store';

export const NotificationsPage: React.FC = () => {
  const { tr } = useLanguage();
  const { notifications, markNotificationRead, markAllNotificationsRead } = useStore();
  const hasUnread = notifications.some((n) => !n.isRead);

  return (
    <div style={{ maxWidth: 760, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: 14 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <h2 style={{ margin: 0, fontSize: 20, color: '#0C4A6E' }}>{tr('Notifications')}</h2>
        {hasUnread && (
          <button
            type="button"
            className="btn btn-outline"
            onClick={() => markAllNotificationsRead()}
            style={{ fontSize: 12.5, padding: '7px 12px' }}
          >
            <CheckCheck size={15} />
            <span>{tr('Mark all read')}</span>
          </button>
        )}
      </div>

      {notifications.length === 0 ? (
        <div className="card" style={{ padding: 36, textAlign: 'center', color: '#64748B' }}>
          {tr('No notifications yet.')}
        </div>
      ) : (
        notifications.map((n) => (
          <div
            key={n.id}
            onClick={() => !n.isRead && markNotificationRead(n.id)}
            className="card"
            style={{
              padding: 14,
              background: n.isRead ? '#ffffff' : '#F0F9FF',
              borderColor: n.isRead ? '#E2E8F0' : '#7DD3FC',
              cursor: n.isRead ? 'default' : 'pointer',
              display: 'flex',
              gap: 12,
              alignItems: 'flex-start',
            }}
          >
            <Bell size={18} color={n.isRead ? '#94A3B8' : '#0284C7'} style={{ marginTop: 2 }} />
            <div style={{ flex: 1 }}>
              <div style={{ fontWeight: n.isRead ? 600 : 700, fontSize: 14 }}>{n.title}</div>
              <div style={{ fontSize: 13, color: '#475569', marginTop: 3 }}>{n.message}</div>
              <div style={{ fontSize: 11.5, color: '#94A3B8', marginTop: 4 }}>{n.createdAt}</div>
            </div>
          </div>
        ))
      )}
    </div>
  );
};

export const InfoPage: React.FC<{ onOpenPrivacy?: () => void }> = ({ onOpenPrivacy }) => {
  const { tr } = useLanguage();
  const { company, currentUser } = useStore();

  const contactName = company.companyName || 'Venkatesh Donta';
  const contactPhone = company.phone || '9028724449';
  const contactAddress = company.address || 'Solapur';

  return (
    <div style={{ maxWidth: 640, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: 16 }}>
      {/* Padmashali Matrimony Contact Card */}
      <div
        style={{
          background: '#ffffff',
          borderRadius: 18,
          border: '1px solid #E2E8F0',
          boxShadow: '0 4px 12px rgba(2, 132, 199, 0.05)',
          overflow: 'hidden',
        }}
      >
        <div
          style={{
            background: '#E0F2FE',
            padding: '14px 18px',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
          }}
        >
          <span style={{ fontSize: 16.5, fontWeight: 800, color: '#0F172A' }}>
            {tr('Padmashali Matrimony')}
          </span>
          <span
            style={{
              background: '#ffffff',
              borderRadius: 20,
              border: '1px solid #BAE6FD',
              padding: '3px 10px',
              fontSize: 11,
              fontWeight: 600,
              color: '#0284C7',
            }}
          >
            v1.0.0
          </span>
        </div>

        <div style={{ padding: 18, display: 'flex', flexDirection: 'column', gap: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div
              style={{
                width: 38,
                height: 38,
                borderRadius: 10,
                background: '#E0F2FE',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#0284C7',
                flexShrink: 0,
              }}
            >
              <Mail size={18} />
            </div>
            <div>
              <div style={{ fontSize: 12, color: '#64748B' }}>{tr('Name')}</div>
              <div style={{ fontSize: 14.5, fontWeight: 700, color: '#0F172A' }}>{contactName}</div>
            </div>
          </div>

          <div style={{ height: 1, background: '#E2E8F0' }} />

          <a
            href={`tel:${contactPhone.trim()}`}
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              textDecoration: 'none',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
              <div
                style={{
                  width: 38,
                  height: 38,
                  borderRadius: 10,
                  background: '#E0F2FE',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  color: '#0284C7',
                  flexShrink: 0,
                }}
              >
                <Phone size={18} />
              </div>
              <div>
                <div style={{ fontSize: 12, color: '#64748B' }}>{tr('Phone')}</div>
                <div style={{ fontSize: 14.5, fontWeight: 700, color: '#0284C7' }}>{contactPhone}</div>
              </div>
            </div>
            <ExternalLink size={15} color="#0284C7" />
          </a>

          <div style={{ height: 1, background: '#E2E8F0' }} />

          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div
              style={{
                width: 38,
                height: 38,
                borderRadius: 10,
                background: '#E0F2FE',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#0284C7',
                flexShrink: 0,
              }}
            >
              <MapPin size={18} />
            </div>
            <div>
              <div style={{ fontSize: 12, color: '#64748B' }}>{tr('Address')}</div>
              <div style={{ fontSize: 14.5, fontWeight: 700, color: '#0F172A' }}>{contactAddress}</div>
            </div>
          </div>
        </div>
      </div>

      {/* Terms & Conditions Card */}
      <div
        style={{
          background: '#ffffff',
          borderRadius: 18,
          border: '1px solid #E2E8F0',
          boxShadow: '0 4px 12px rgba(2, 132, 199, 0.05)',
          overflow: 'hidden',
        }}
      >
        <div
          style={{
            background: '#E0F2FE',
            padding: '13px 18px',
            display: 'flex',
            alignItems: 'center',
            gap: 10,
          }}
        >
          <Shield size={18} color="#0284C7" />
          <span style={{ fontSize: 15.5, fontWeight: 700, color: '#0F172A' }}>
            Terms &amp; Conditions
          </span>
        </div>
        <div style={{ padding: 18, fontSize: 13.5, lineHeight: 1.6, color: '#475569' }}>
          Accounts are created and verified by Padmashali Matrimony Admin. Subscriptions grant matchmaking access for the agreed period. Profile photos and family details are strictly confidential.
        </div>
      </div>

      {/* Privacy Policy Card */}
      <button
        type="button"
        onClick={onOpenPrivacy}
        style={{
          width: '100%',
          background: '#ffffff',
          borderRadius: 18,
          border: '1px solid #E2E8F0',
          boxShadow: '0 4px 12px rgba(2, 132, 199, 0.05)',
          padding: '14px 18px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          cursor: onOpenPrivacy ? 'pointer' : 'default',
          textAlign: 'left',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
          <div
            style={{
              width: 38,
              height: 38,
              borderRadius: 10,
              background: '#E0F2FE',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              color: '#0284C7',
              flexShrink: 0,
            }}
          >
            <Shield size={18} />
          </div>
          <div>
            <div style={{ fontSize: 15, fontWeight: 700, color: '#0F172A' }}>
              {tr('Privacy Policy')}
            </div>
            <div style={{ fontSize: 12.5, color: '#0284C7', marginTop: 2 }}>
              View Privacy Policy for {currentUser?.fullName || 'Member'}
            </div>
          </div>
        </div>
        <ExternalLink size={16} color="#0284C7" />
      </button>

      {/* Made with Bitnology */}
      <div
        style={{
          marginTop: 8,
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          gap: 6,
          color: '#64748B',
          fontSize: 12.5,
        }}
      >
        <span>Made with</span>
        <img
          src="/images/bitnology_logo.png"
          alt="Bitnology"
          style={{ height: 28, objectFit: 'contain' }}
        />
      </div>
    </div>
  );
};

export const PrivacyPolicyPage: React.FC = () => {
  const { tr } = useLanguage();
  return (
    <div style={{ maxWidth: 760, margin: '0 auto' }}>
      <div className="card" style={{ padding: 24 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 14 }}>
          <Shield size={22} color="#0284C7" />
          <h2 style={{ margin: 0, fontSize: 20, color: '#0C4A6E' }}>
            {tr('Privacy Policy')}
          </h2>
        </div>
        <div style={{ fontSize: 14, lineHeight: 1.7, color: '#334155' }}>
          <p>
            Padmashali Matrimony respects your privacy and protects the personal, family, and contact information you share on this platform.
          </p>
          <p>
            Your profile information and biodata are used solely to facilitate genuine matrimonial matchmaking within the community. We do not sell or share your personal data with third-party advertisers.
          </p>
          <p>
            For any account updates, deletion requests, or privacy questions, please contact the Padmashali Matrimony admin team listed on the Info page.
          </p>
        </div>
      </div>
    </div>
  );
};
