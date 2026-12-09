import React, { useState } from 'react';
import { ChevronLeft, ChevronRight, User, X } from 'lucide-react';
import type { ProfileModel, RequestStatus } from '../types/models';
import { useLanguage } from '../services/i18n';

export const ConfirmModal: React.FC<{
  open: boolean;
  title: string;
  message: string;
  confirmLabel?: string;
  cancelLabel?: string;
  danger?: boolean;
  busy?: boolean;
  onConfirm: () => void;
  onCancel: () => void;
}> = ({
  open,
  title,
  message,
  confirmLabel = 'Confirm',
  cancelLabel = 'Cancel',
  danger = false,
  busy = false,
  onConfirm,
  onCancel,
}) => {
  const { tr } = useLanguage();
  if (!open) return null;
  return (
    <div className="modal-backdrop" onClick={() => !busy && onCancel()}>
      <div className="modal-card" onClick={(e) => e.stopPropagation()}>
        <h3 style={{ margin: '0 0 8px', fontSize: 18, fontWeight: 700 }}>
          {tr(title)}
        </h3>
        <p style={{ margin: '0 0 20px', fontSize: 14, color: '#475569', lineHeight: 1.5 }}>
          {tr(message)}
        </p>
        <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
          <button
            type="button"
            className="btn btn-outline"
            disabled={busy}
            onClick={onCancel}
          >
            {tr(cancelLabel)}
          </button>
          <button
            type="button"
            className={`btn ${danger ? 'btn-danger' : 'btn-primary'}`}
            disabled={busy}
            onClick={onConfirm}
          >
            {busy ? '...' : tr(confirmLabel)}
          </button>
        </div>
      </div>
    </div>
  );
};

export const FullScreenGalleryModal: React.FC<{
  images: string[];
  initialIndex?: number;
  title: string;
  onClose: () => void;
}> = ({ images, initialIndex = 0, title, onClose }) => {
  const [idx, setIdx] = useState(
    Math.max(0, Math.min(initialIndex, Math.max(0, images.length - 1)))
  );
  if (images.length === 0) return null;

  return (
    <div
      className="modal-backdrop"
      style={{ background: 'rgba(15, 23, 42, 0.92)' }}
      onClick={onClose}
    >
      <div
        style={{
          position: 'relative',
          maxWidth: 880,
          width: '100%',
          maxHeight: '90vh',
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
        }}
        onClick={(e) => e.stopPropagation()}
      >
        <div
          style={{
            width: '100%',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            color: '#fff',
            marginBottom: 12,
          }}
        >
          <span style={{ fontWeight: 600, fontSize: 15 }}>
            {title} ({idx + 1} / {images.length})
          </span>
          <button
            type="button"
            onClick={onClose}
            style={{
              background: 'rgba(255,255,255,0.16)',
              border: 0,
              borderRadius: 999,
              width: 36,
              height: 36,
              color: '#fff',
              cursor: 'pointer',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <X size={20} />
          </button>
        </div>

        <div
          style={{
            position: 'relative',
            width: '100%',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          {images.length > 1 && (
            <button
              type="button"
              onClick={() =>
                setIdx((p) => (p - 1 + images.length) % images.length)
              }
              style={{
                position: 'absolute',
                left: 8,
                background: 'rgba(255,255,255,0.2)',
                border: 0,
                borderRadius: 999,
                width: 40,
                height: 40,
                color: '#fff',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <ChevronLeft size={22} />
            </button>
          )}
          <img
            src={images[idx]}
            alt={title}
            style={{
              maxWidth: '100%',
              maxHeight: '78vh',
              borderRadius: 12,
              objectFit: 'contain',
              background: '#0f172a',
            }}
          />
          {images.length > 1 && (
            <button
              type="button"
              onClick={() => setIdx((p) => (p + 1) % images.length)}
              style={{
                position: 'absolute',
                right: 8,
                background: 'rgba(255,255,255,0.2)',
                border: 0,
                borderRadius: 999,
                width: 40,
                height: 40,
                color: '#fff',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <ChevronRight size={22} />
            </button>
          )}
        </div>
      </div>
    </div>
  );
};

const BADGE_MAP: Record<RequestStatus, { label: string; bg: string }> = {
  ADMIN_PENDING: { label: 'Waiting for admin approval', bg: '#1D4ED8' },
  PENDING: { label: 'Pending', bg: '#D97706' },
  ACCEPTED: { label: 'Accepted', bg: '#16A34A' },
  REJECTED: { label: 'Rejected', bg: '#DC2626' },
  CANCELLED: { label: 'Cancelled', bg: '#64748B' },
};

export const ProfileCard: React.FC<{
  profile: ProfileModel;
  statusBadge?: RequestStatus;
  onClick: () => void;
}> = ({ profile, statusBadge, onClick }) => {
  const { tr } = useLanguage();
  const [imgError, setImgError] = useState(false);

  // Slot 0 is Biodata; personal photos start at index 1 (fallback to slot 0 if only 1)
  const displayPhoto =
    profile.photos.length > 1
      ? profile.photos[
          profile.primaryPhotoIndex > 0 &&
          profile.primaryPhotoIndex < profile.photos.length
            ? profile.primaryPhotoIndex
            : 1
        ]
      : profile.photos[0];

  const city = profile.city.trim() || profile.nativePlace.trim();

  return (
    <div
      onClick={onClick}
      role="button"
      tabIndex={0}
      onKeyDown={(e) => {
        if (e.key === 'Enter' || e.key === ' ') onClick();
      }}
      style={{
        background: '#ffffff',
        borderRadius: 22,
        border: '2.5px solid #ffffff',
        boxShadow: '0 6px 18px rgba(2, 132, 199, 0.13)',
        overflow: 'hidden',
        cursor: 'pointer',
        display: 'flex',
        flexDirection: 'column',
        transition: 'transform 0.15s ease, box-shadow 0.15s ease',
      }}
    >
      <div
        style={{
          position: 'relative',
          aspectRatio: '3 / 3.4',
          background:
            'linear-gradient(180deg, rgba(14,165,233,0.45) 0%, #bae6fd 65%, #f0f9ff 100%)',
          overflow: 'hidden',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        {displayPhoto && !imgError ? (
          <img
            src={displayPhoto}
            alt={profile.fullName}
            onError={() => setImgError(true)}
            style={{
              width: '100%',
              height: '100%',
              objectFit: 'cover',
              objectPosition: 'top center',
            }}
          />
        ) : (
          <User size={84} color="rgba(255,255,255,0.65)" />
        )}

        {statusBadge && (
          <span
            style={{
              position: 'absolute',
              top: 10,
              left: 10,
              right: 10,
              display: 'inline-block',
              width: 'fit-content',
              maxWidth: 'calc(100% - 20px)',
              padding: '4px 10px',
              borderRadius: 999,
              background: BADGE_MAP[statusBadge].bg,
              color: '#ffffff',
              fontSize: 11,
              fontWeight: 700,
              boxShadow: '0 2px 6px rgba(0,0,0,0.16)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {tr(BADGE_MAP[statusBadge].label)}
          </span>
        )}
      </div>

      <div style={{ padding: '10px 12px 12px', background: '#ffffff' }}>
        <div
          style={{
            color: '#0F172A',
            fontSize: 14.5,
            fontWeight: 700,
            lineHeight: 1.25,
            wordBreak: 'break-word',
          }}
        >
          {profile.fullName}
        </div>
        <div
          style={{
            marginTop: 4,
            color: '#475569',
            fontSize: 12,
            fontWeight: 500,
          }}
        >
          {city ? `${profile.age} ${tr('yrs')} • ${city}` : `${profile.age} ${tr('yrs')}`}
        </div>
      </div>
    </div>
  );
};
