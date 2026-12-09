import React, { useEffect, useMemo, useState } from 'react';
import { ChevronLeft, ChevronRight, Search, SlidersHorizontal, X } from 'lucide-react';
import type { ProfileModel, RequestStatus } from '../types/models';
import { useLanguage } from '../services/i18n';
import { useStore } from '../services/store';
import { ProfileCard } from '../components/Common';

const PAGE_SIZE = 6;

const PaginatedGrid: React.FC<{
  items: { profile: ProfileModel; badge?: RequestStatus }[];
  emptyMessage: string;
  onSelect: (p: ProfileModel) => void;
  extraFooter?: React.ReactNode;
}> = ({ items, emptyMessage, onSelect, extraFooter }) => {
  const [page, setPage] = useState(0);

  useEffect(() => {
    setPage(0);
  }, [items.length]);

  if (items.length === 0) {
    return (
      <div className="card" style={{ padding: 36, textAlign: 'center', color: '#64748B' }}>
        {emptyMessage}
      </div>
    );
  }

  const totalPages = Math.max(1, Math.ceil(items.length / PAGE_SIZE));
  const safePage = Math.min(page, totalPages - 1);
  const start = safePage * PAGE_SIZE;
  const pageItems = items.slice(start, start + PAGE_SIZE);

  return (
    <div>
      <div className="profile-grid">
        {pageItems.map(({ profile, badge }) => (
          <ProfileCard
            key={profile.backendId}
            profile={profile}
            statusBadge={badge}
            onClick={() => onSelect(profile)}
          />
        ))}
      </div>

      {items.length > 0 && (
        <div
          style={{
            marginTop: 18,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 10,
          }}
        >
          <button
            type="button"
            className="btn btn-outline"
            disabled={safePage === 0}
            onClick={() => setPage((p) => Math.max(0, p - 1))}
            style={{ padding: '7px 12px' }}
          >
            <ChevronLeft size={16} />
          </button>
          <span style={{ fontSize: 13.5, fontWeight: 600, color: '#334155' }}>
            Page {safePage + 1} of {totalPages}
          </span>
          <button
            type="button"
            className="btn btn-outline"
            disabled={safePage >= totalPages - 1}
            onClick={() => setPage((p) => Math.min(totalPages - 1, p + 1))}
            style={{ padding: '7px 12px' }}
          >
            <ChevronRight size={16} />
          </button>
        </div>
      )}

      {extraFooter}
    </div>
  );
};

export const DashboardPage: React.FC<{
  onSelectProfile: (profile: ProfileModel) => void;
}> = ({ onSelectProfile }) => {
  const { tr } = useLanguage();
  const {
    role,
    grooms,
    requests,
    subscription,
    hasMoreGrooms,
    isLoadingMoreGrooms,
    loadMoreGrooms,
  } = useStore();

  const [brideTab, setBrideTab] = useState<'added' | 'accepted' | 'pending'>('added');
  const [groomTab, setGroomTab] = useState<'pending' | 'accepted' | 'rejected'>('pending');
  const [search, setSearch] = useState('');
  const [showFilters, setShowFilters] = useState(false);
  const [maritalFilter, setMaritalFilter] = useState('');
  const [cityFilter, setCityFilter] = useState('');

  const requestByGroomId = useMemo(() => {
    const map = new Map<number, RequestStatus>();
    requests.forEach((r) => map.set(r.profile.backendId, r.status));
    return map;
  }, [requests]);

  const filteredGrooms = useMemo(() => {
    const q = search.trim().toLowerCase();
    const mFilter = maritalFilter.trim().toLowerCase();
    const cFilter = cityFilter.trim().toLowerCase();
    return grooms
      .filter((g) => {
        const status = requestByGroomId.get(g.backendId);
        if (status === 'PENDING' || status === 'ADMIN_PENDING' || status === 'ACCEPTED') {
          return false;
        }
        if (q) {
          const hay = `${g.fullName} ${g.city} ${g.nativePlace} ${g.occupation} ${g.education}`.toLowerCase();
          if (!hay.includes(q)) return false;
        }
        if (mFilter && g.maritalStatus.toLowerCase() !== mFilter) return false;
        if (cFilter && !`${g.city} ${g.nativePlace}`.toLowerCase().includes(cFilter)) {
          return false;
        }
        return true;
      })
      .map((g) => ({
        profile: g,
        badge: requestByGroomId.get(g.backendId),
      }));
  }, [grooms, search, maritalFilter, cityFilter, requestByGroomId]);

  const requestedGrooms = useMemo(
    () => requests.map((r) => ({ profile: r.profile, badge: r.status })),
    [requests]
  );

  const groomTabItems = useMemo(() => {
    const want: RequestStatus =
      groomTab === 'accepted'
        ? 'ACCEPTED'
        : groomTab === 'rejected'
        ? 'REJECTED'
        : 'PENDING';
    return requests
      .filter((r) => r.status === want)
      .map((r) => ({ profile: r.profile, badge: r.status }));
  }, [requests, groomTab]);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      {subscription.status === 'EXPIRED' && (
        <div
          style={{
            padding: '12px 16px',
            borderRadius: 14,
            background: '#FEF2F2',
            border: '1px solid #FECACA',
            color: '#991B1B',
            fontSize: 13.5,
            fontWeight: 600,
          }}
        >
          {tr('Your Subscription is Expired')} — Please renew your subscription to view full details and send requests.
        </div>
      )}

      {role === 'BRIDE' ? (
        <>
          <div
            style={{
              display: 'grid',
              gridTemplateColumns: 'repeat(3, 1fr)',
              borderBottom: '1px solid #E2E8F0',
              background: '#ffffff',
              margin: '-4px -4px 4px',
            }}
          >
            {(
              [
                {
                  id: 'added',
                  label: `Added (${
                    grooms.filter((g) => {
                      const s = requestByGroomId.get(g.backendId);
                      return s !== 'PENDING' && s !== 'ADMIN_PENDING' && s !== 'ACCEPTED';
                    }).length
                  })`,
                },
                {
                  id: 'accepted',
                  label: `Accepted (${requests.filter((r) => r.status === 'ACCEPTED').length})`,
                },
                {
                  id: 'pending',
                  label: `Pending (${
                    requests.filter((r) => r.status === 'PENDING' || r.status === 'ADMIN_PENDING').length
                  })`,
                },
              ] as const
            ).map((t) => {
              const active = brideTab === t.id;
              return (
                <button
                  key={t.id}
                  type="button"
                  onClick={() => setBrideTab(t.id)}
                  style={{
                    padding: '12px 8px',
                    border: 0,
                    borderBottom: active ? '2.5px solid #0284C7' : '2.5px solid transparent',
                    background: 'transparent',
                    color: active ? '#0284C7' : '#64748B',
                    fontSize: 13.5,
                    fontWeight: active ? 700 : 500,
                    cursor: 'pointer',
                  }}
                >
                  {t.label}
                </button>
              );
            })}
          </div>

          {brideTab === 'added' && (
            <>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 10 }}>
                <h2 style={{ margin: 0, fontSize: 18, fontWeight: 700, color: '#0C4A6E' }}>
                  {tr('Available Grooms')}
                </h2>

                <div style={{ display: 'flex', gap: 8, flex: '1 1 280px', maxWidth: 440 }}>
                  <div style={{ position: 'relative', flex: 1 }}>
                    <Search
                      size={16}
                      color="#64748B"
                      style={{ position: 'absolute', left: 12, top: '50%', transform: 'translateY(-50%)' }}
                    />
                    <input
                      type="text"
                      className="input-field"
                      style={{ paddingLeft: 36 }}
                      value={search}
                      onChange={(e) => setSearch(e.target.value)}
                      placeholder={tr('Search by name, city, occupation...')}
                    />
                  </div>
                </div>
              </div>

              {showFilters && (
                <div className="card" style={{ padding: 14, display: 'flex', flexWrap: 'wrap', gap: 10, alignItems: 'center' }}>
                  <select
                    className="input-field"
                    style={{ maxWidth: 200 }}
                    value={maritalFilter}
                    onChange={(e) => setMaritalFilter(e.target.value)}
                  >
                    <option value="">All Marital Status</option>
                    <option value="Never Married">Never Married</option>
                    <option value="Divorced">Divorced</option>
                    <option value="Widowed">Widowed</option>
                  </select>
                  <input
                    type="text"
                    className="input-field"
                    style={{ maxWidth: 200 }}
                    placeholder="Filter by city..."
                    value={cityFilter}
                    onChange={(e) => setCityFilter(e.target.value)}
                  />
                  {(maritalFilter || cityFilter || search) && (
                    <button
                      type="button"
                      className="btn btn-outline"
                      onClick={() => {
                        setMaritalFilter('');
                        setCityFilter('');
                        setSearch('');
                      }}
                    >
                      <X size={15} /> Clear
                    </button>
                  )}
                </div>
              )}

              <PaginatedGrid
                items={filteredGrooms}
                emptyMessage="No groom profiles match your search."
                onSelect={onSelectProfile}
                extraFooter={
                  hasMoreGrooms ? (
                    <div style={{ textAlign: 'center', marginTop: 16 }}>
                      <button
                        type="button"
                        className="btn btn-outline"
                        disabled={isLoadingMoreGrooms}
                        onClick={() => loadMoreGrooms()}
                      >
                        {isLoadingMoreGrooms ? 'Loading...' : 'Load More Grooms'}
                      </button>
                    </div>
                  ) : null
                }
              />
            </>
          )}

          {(brideTab === 'accepted' || brideTab === 'pending') && (
            <>
              <h2 style={{ margin: 0, fontSize: 18, fontWeight: 700, color: '#0C4A6E' }}>
                {brideTab === 'accepted' ? tr('Accepted') : tr('Pending')}
              </h2>
              <PaginatedGrid
                items={requestedGrooms.filter((item) =>
                  brideTab === 'accepted'
                    ? item.badge === 'ACCEPTED'
                    : item.badge === 'PENDING' || item.badge === 'ADMIN_PENDING'
                )}
                emptyMessage={
                  brideTab === 'accepted'
                    ? 'No accepted requests yet.'
                    : 'No pending requests yet.'
                }
                onSelect={onSelectProfile}
              />
            </>
          )}
        </>
      ) : (
        <>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
            <button
              type="button"
              className={`btn ${groomTab === 'pending' ? 'btn-primary' : 'btn-outline'}`}
              onClick={() => setGroomTab('pending')}
            >
              {tr('Pending Requests')} (
              {requests.filter((r) => r.status === 'PENDING').length})
            </button>
            <button
              type="button"
              className={`btn ${groomTab === 'accepted' ? 'btn-primary' : 'btn-outline'}`}
              onClick={() => setGroomTab('accepted')}
            >
              {tr('Accepted')} (
              {requests.filter((r) => r.status === 'ACCEPTED').length})
            </button>
            <button
              type="button"
              className={`btn ${groomTab === 'rejected' ? 'btn-primary' : 'btn-outline'}`}
              onClick={() => setGroomTab('rejected')}
            >
              {tr('Rejected')} (
              {requests.filter((r) => r.status === 'REJECTED').length})
            </button>
          </div>

          <PaginatedGrid
            items={groomTabItems}
            emptyMessage={
              groomTab === 'pending'
                ? 'No pending bride requests.'
                : groomTab === 'accepted'
                ? 'No accepted connections yet.'
                : 'No rejected requests.'
            }
            onSelect={onSelectProfile}
          />
        </>
      )}
    </div>
  );
};
