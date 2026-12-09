import React, { useState } from 'react';
import {
  ArrowLeft,
  Check,
  ExternalLink,
  FileText,
  Send,
  User,
  X,
} from 'lucide-react';
import type { ProfileModel, RequestStatus } from '../types/models';
import { useLanguage } from '../services/i18n';
import { useStore } from '../services/store';
import { ConfirmModal, FullScreenGalleryModal } from '../components/Common';

const InfoSection: React.FC<{
  title: string;
  rows: [string, string][];
}> = ({ title, rows }) => {
  const { tr } = useLanguage();
  return (
    <div className="card" style={{ overflow: 'hidden' }}>
      <div
        style={{
          padding: '12px 16px',
          background: 'rgba(224, 242, 254, 0.55)',
          borderBottom: '1px solid #BAE6FD',
          fontWeight: 800,
          fontSize: 13.5,
          letterSpacing: 0.4,
          color: '#0C4A6E',
        }}
      >
        {tr(title).toUpperCase()}
      </div>
      <div style={{ padding: '4px 16px' }}>
        {rows.map(([k, v], i) => (
          <React.Fragment key={k}>
            {i > 0 && <hr className="dashed-divider" />}
            <div
              style={{
                display: 'flex',
                gap: 12,
                padding: '11px 0',
                fontSize: 13.5,
              }}
            >
              <div style={{ flex: 2, color: '#64748B' }}>{tr(k)}</div>
              <div style={{ flex: 3, fontWeight: 700, color: '#0F172A', wordBreak: 'break-word' }}>
                {v.trim() || '—'}
              </div>
            </div>
          </React.Fragment>
        ))}
      </div>
    </div>
  );
};

const ConnectionTimeline: React.FC<{
  status: RequestStatus;
  requestDate: string;
  responseDate: string | null;
}> = ({ status, requestDate, responseDate }) => {
  const { tr } = useLanguage();
  const isAdminPending = status === 'ADMIN_PENDING';
  const isAccepted = status === 'ACCEPTED';
  const isRejected = status === 'REJECTED';
  const isPending = status === 'PENDING';

  const adminDone = !isAdminPending;
  const line1Color = isAdminPending ? '#D97706' : '#16A34A';
  const line2Color = isAccepted
    ? '#16A34A'
    : isRejected
    ? '#DC2626'
    : isPending
    ? '#D97706'
    : '#CBD5E1';

  const adminLabel = isAdminPending
    ? 'Admin Review'
    : isPending || isAccepted
    ? 'Admin Accepted'
    : 'Admin Processed';
  const adminSub = isAdminPending
    ? 'Waiting for approval'
    : responseDate || (isPending || isAccepted ? 'Approved' : 'Processed');

  const stage3Label = isAccepted
    ? 'Groom Accepted'
    : isRejected
    ? 'Rejected'
    : isPending
    ? 'With Groom'
    : 'Groom';
  const stage3Sub =
    responseDate ||
    (isAdminPending
      ? 'Waiting for admin approval'
      : isAccepted || isRejected
      ? 'Responded'
      : 'Awaiting Groom');

  const dot = (bg: string, border: string, icon?: 'check' | 'close') => (
    <div
      style={{
        width: 26,
        height: 26,
        borderRadius: 999,
        background: bg,
        border: `2px solid ${border}`,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        color: '#fff',
        flexShrink: 0,
      }}
    >
      {icon === 'check' && <Check size={14} />}
      {icon === 'close' && <X size={14} />}
    </div>
  );

  return (
    <div className="card" style={{ padding: 16 }}>
      <div style={{ fontWeight: 700, fontSize: 15, color: '#0F172A', marginBottom: 14 }}>
        {tr('Connection Status')}
      </div>
      <div style={{ display: 'flex', alignItems: 'center', padding: '0 24px' }}>
        {dot('#16A34A', '#16A34A', 'check')}
        <div style={{ flex: 1, height: 3, background: line1Color }} />
        {dot(
          adminDone ? '#16A34A' : '#fff',
          isAdminPending ? '#D97706' : '#16A34A',
          adminDone ? 'check' : undefined
        )}
        <div style={{ flex: 1, height: 3, background: line2Color }} />
        {dot(
          isAccepted ? '#16A34A' : isRejected ? '#DC2626' : '#fff',
          isAccepted ? '#16A34A' : isRejected ? '#DC2626' : isPending ? '#D97706' : '#94A3B8',
          isAccepted ? 'check' : isRejected ? 'close' : undefined
        )}
      </div>
      <div style={{ display: 'flex', marginTop: 8, textAlign: 'center', fontSize: 12 }}>
        <div style={{ flex: 1 }}>
          <div style={{ fontWeight: 700 }}>Request Sent</div>
          <div style={{ color: '#64748B', fontSize: 11 }}>{requestDate}</div>
        </div>
        <div style={{ flex: 1 }}>
          <div style={{ fontWeight: 700 }}>{adminLabel}</div>
          <div style={{ color: '#64748B', fontSize: 11 }}>{adminSub}</div>
        </div>
        <div style={{ flex: 1 }}>
          <div style={{ fontWeight: 700 }}>{stage3Label}</div>
          <div style={{ color: '#64748B', fontSize: 11 }}>{stage3Sub}</div>
        </div>
      </div>
    </div>
  );
};

export const ProfileDetailPage: React.FC<{
  profile: ProfileModel;
  onBack: () => void;
  onToast: (msg: string) => void;
}> = ({ profile, onBack, onToast }) => {
  const { tr } = useLanguage();
  const { role, requests, sendMatchRequest, respondMatchRequest } = useStore();
  const [gallery, setGallery] = useState<{ images: string[]; index: number; title: string } | null>(null);
  const [confirmAction, setConfirmAction] = useState<'SEND' | 'ACCEPT' | 'REJECT' | null>(null);
  const [busy, setBusy] = useState(false);

  const existingReq = requests.find(
    (r) => r.profile.backendId === profile.backendId
  );

  const biodataPhoto = profile.photos[0] || '';
  const galleryPhotos = profile.photos.length > 1 ? profile.photos.slice(1) : [];

  const handleConfirm = async () => {
    if (!confirmAction || busy) return;
    setBusy(true);
    try {
      if (confirmAction === 'SEND') {
        await sendMatchRequest(profile.backendId);
        onToast('Match request sent successfully.');
      } else if (existingReq) {
        await respondMatchRequest(existingReq.id, confirmAction);
        onToast(
          confirmAction === 'ACCEPT'
            ? 'Match request accepted.'
            : 'Match request rejected.'
        );
      }
      setConfirmAction(null);
    } catch (e) {
      onToast(e instanceof Error ? e.message : 'Action failed');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14, maxWidth: 820, margin: '0 auto' }}>
      <div>
        <button type="button" className="btn btn-outline" onClick={onBack}>
          <ArrowLeft size={16} />
          <span>{tr('Back')}</span>
        </button>
      </div>

      {/* Photo Gallery Card */}
      <div className="card" style={{ overflow: 'hidden' }}>
        <div
          onClick={() =>
            galleryPhotos.length > 0 &&
            setGallery({ images: galleryPhotos, index: 0, title: profile.fullName })
          }
          style={{
            height: 290,
            background: '#E0F2FE',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            cursor: galleryPhotos.length > 0 ? 'pointer' : 'default',
            position: 'relative',
          }}
        >
          {galleryPhotos[0] ? (
            <img
              src={galleryPhotos[0]}
              alt={profile.fullName}
              style={{ width: '100%', height: '100%', objectFit: 'contain', background: '#F4FAFF' }}
            />
          ) : (
            <User size={96} color="#0284C7" style={{ opacity: 0.45 }} />
          )}
          {galleryPhotos.length > 1 && (
            <span
              style={{
                position: 'absolute',
                bottom: 12,
                right: 12,
                background: 'rgba(15, 23, 42, 0.72)',
                color: '#fff',
                padding: '4px 10px',
                borderRadius: 999,
                fontSize: 12,
                fontWeight: 600,
              }}
            >
              1 / {galleryPhotos.length} Photos
            </span>
          )}
        </div>

        <div style={{ padding: 18 }}>
          <h2 style={{ margin: 0, fontSize: 22, fontWeight: 800, color: '#0F172A' }}>
            {profile.fullName}
          </h2>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 10 }}>
            <span style={{ padding: '4px 12px', borderRadius: 999, background: '#E0F2FE', color: '#0284C7', fontSize: 12.5, fontWeight: 600 }}>
              {profile.age} {tr('yrs')}
            </span>
            {profile.height && (
              <span style={{ padding: '4px 12px', borderRadius: 999, background: '#E0F2FE', color: '#0284C7', fontSize: 12.5, fontWeight: 600 }}>
                {profile.height}
              </span>
            )}
            {profile.maritalStatus && (
              <span style={{ padding: '4px 12px', borderRadius: 999, background: '#E0F2FE', color: '#0284C7', fontSize: 12.5, fontWeight: 600 }}>
                {profile.maritalStatus}
              </span>
            )}
          </div>
          {(profile.occupation || profile.city) && (
            <div style={{ marginTop: 10, fontSize: 13.5, color: '#475569', fontWeight: 500 }}>
              {[profile.occupation, profile.city].filter(Boolean).join(' • ')}
            </div>
          )}

          {/* Action Buttons */}
          {role === 'BRIDE' && !existingReq && (
            <div style={{ marginTop: 16 }}>
              <button
                type="button"
                className="btn btn-primary"
                onClick={() => setConfirmAction('SEND')}
                style={{ width: '100%' }}
              >
                <Send size={16} />
                <span>{tr('Send Match Request')}</span>
              </button>
            </div>
          )}

          {role === 'GROOM' && existingReq?.status === 'PENDING' && (
            <div style={{ marginTop: 16, display: 'flex', gap: 10 }}>
              <button
                type="button"
                className="btn btn-outline"
                style={{ flex: 1, borderColor: '#FECACA', color: '#DC2626' }}
                onClick={() => setConfirmAction('REJECT')}
              >
                <X size={16} />
                <span>{tr('Reject')}</span>
              </button>
              <button
                type="button"
                className="btn btn-success"
                style={{ flex: 1 }}
                onClick={() => setConfirmAction('ACCEPT')}
              >
                <Check size={16} />
                <span>{tr('Accept')}</span>
              </button>
            </div>
          )}
        </div>
      </div>

      {existingReq && (
        <ConnectionTimeline
          status={existingReq.status}
          requestDate={existingReq.requestDate}
          responseDate={existingReq.responseDate}
        />
      )}

      {/* Separate Biodata Section */}
      {biodataPhoto && (
        <div className="card" style={{ overflow: 'hidden' }}>
          <div
            style={{
              padding: '12px 16px',
              background: 'rgba(224, 242, 254, 0.55)',
              borderBottom: '1px solid #BAE6FD',
              fontWeight: 800,
              fontSize: 13.5,
              color: '#0C4A6E',
            }}
          >
            {tr('Biodata').toUpperCase()}
          </div>
          <div
            onClick={() =>
              setGallery({ images: [biodataPhoto], index: 0, title: tr('Biodata') })
            }
            style={{
              padding: 14,
              display: 'flex',
              alignItems: 'center',
              gap: 14,
              cursor: 'pointer',
            }}
          >
            <img
              src={biodataPhoto}
              alt="Biodata"
              style={{
                width: 66,
                height: 86,
                objectFit: 'cover',
                borderRadius: 10,
                border: '1px solid #BAE6FD',
              }}
            />
            <div style={{ flex: 1 }}>
              <div style={{ fontWeight: 700, fontSize: 14.5 }}>{tr('Biodata Document')}</div>
              <div style={{ fontSize: 12.5, color: '#64748B', marginTop: 3 }}>
                Tap to view full screen
              </div>
            </div>
            <FileText size={20} color="#0284C7" />
          </div>
        </div>
      )}

      <InfoSection
        title="1. Basic Details"
        rows={[
          ['Name', profile.fullName],
          ['Gender', profile.role === 'BRIDE' ? 'Bride' : 'Groom'],
          ['Date of Birth', profile.dob ? `${profile.dob} (${profile.age} yrs)` : `${profile.age} yrs`],
          ['Height', profile.height],
          ['Marital Status', profile.maritalStatus],
          ['Mother Tongue', profile.motherTongue],
          ['Known Languages', profile.knownLanguages],
        ]}
      />

      <InfoSection
        title="2. Community"
        rows={[
          ['Religion', profile.religion],
          ['Caste', profile.caste],
          ['Gotra', profile.gotra],
        ]}
      />

      <InfoSection
        title="3. Horoscope"
        rows={[
          ['Time of Birth', profile.timeOfBirth],
          ['Place of Birth', profile.placeOfBirth],
          ['Rashi', profile.rashi],
        ]}
      />

      <InfoSection
        title="4. Education & Career"
        rows={[
          ['Qualification', profile.education],
          ['Occupation', profile.occupation],
          ['Company', profile.employer],
          ['Annual Income', profile.annualIncome],
        ]}
      />

      <InfoSection
        title="5. Family"
        rows={[
          ['Father', profile.fatherName],
          ['Mother', profile.motherName],
          ['Brothers', profile.brothers],
          ['Brother Details', profile.brotherDetails],
          ['Sisters', profile.sisters],
          ['Sister Details', profile.sisterDetails],
        ]}
      />

      <InfoSection
        title="6. Contact & Address"
        rows={[
          ['Mobile Number', profile.phone],
          ['WhatsApp Number', profile.whatsappNumber],
          ['Address', profile.addressLine],
          ['City', profile.city],
          ['State', profile.state],
          ['Country', profile.country],
        ]}
      />

      <div className="card" style={{ overflow: 'hidden' }}>
        <div
          style={{
            padding: '12px 16px',
            background: 'rgba(224, 242, 254, 0.55)',
            borderBottom: '1px solid #BAE6FD',
            fontWeight: 800,
            fontSize: 13.5,
            color: '#0C4A6E',
          }}
        >
          {tr('7. Social Profiles').toUpperCase()}
        </div>
        <div style={{ padding: 16 }}>
          {profile.instagramUrl || profile.facebookUrl ? (
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
              {profile.instagramUrl && (
                <a
                  href={profile.instagramUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="btn btn-outline"
                  style={{ textDecoration: 'none' }}
                >
                  <span>Instagram</span>
                  <ExternalLink size={14} />
                </a>
              )}
              {profile.facebookUrl && (
                <a
                  href={profile.facebookUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="btn btn-outline"
                  style={{ textDecoration: 'none' }}
                >
                  <span>Facebook</span>
                  <ExternalLink size={14} />
                </a>
              )}
            </div>
          ) : (
            <div style={{ fontSize: 13.5, color: '#64748B' }}>No social profiles added.</div>
          )}
        </div>
      </div>

      {gallery && (
        <FullScreenGalleryModal
          images={gallery.images}
          initialIndex={gallery.index}
          title={gallery.title}
          onClose={() => setGallery(null)}
        />
      )}

      <ConfirmModal
        open={confirmAction !== null}
        title={
          confirmAction === 'SEND'
            ? 'Send Match Request?'
            : confirmAction === 'ACCEPT'
            ? 'Accept Request?'
            : 'Reject Request?'
        }
        message={
          confirmAction === 'SEND'
            ? `Send a match request to ${profile.fullName}?`
            : confirmAction === 'ACCEPT'
            ? `Accept the match request from ${profile.fullName}?`
            : `Reject the match request from ${profile.fullName}?`
        }
        confirmLabel={
          confirmAction === 'SEND'
            ? 'Send'
            : confirmAction === 'ACCEPT'
            ? 'Accept'
            : 'Reject'
        }
        danger={confirmAction === 'REJECT'}
        busy={busy}
        onConfirm={handleConfirm}
        onCancel={() => setConfirmAction(null)}
      />
    </div>
  );
};
