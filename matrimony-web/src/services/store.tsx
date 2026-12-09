import React, { createContext, useCallback, useContext, useState } from 'react';
import type {
  CompanyDetails,
  MatchRequestModel,
  NotificationItem,
  PaymentRecord,
  PaymentStatus,
  ProfileModel,
  RequestStatus,
  SubscriptionStatus,
  SubscriptionSummary,
  UserRole,
} from '../types/models';
import { apiClient } from './apiClient';

interface StoreState {
  role: UserRole | null;
  currentUser: ProfileModel | null;
  grooms: ProfileModel[];
  requests: MatchRequestModel[];
  payments: PaymentRecord[];
  notifications: NotificationItem[];
  subscription: SubscriptionSummary;
  company: CompanyDetails;
  isLoading: boolean;
  isLoadingMoreGrooms: boolean;
  hasMoreGrooms: boolean;
  lastError: string | null;
  loadAll: (role: UserRole) => Promise<void>;
  loadMoreGrooms: () => Promise<void>;
  sendMatchRequest: (groomId: number) => Promise<void>;
  respondMatchRequest: (requestId: number, action: 'ACCEPT' | 'REJECT') => Promise<void>;
  patchMyProfile: (payload: Record<string, unknown>) => Promise<ProfileModel>;
  uploadPhoto: (blob: Blob, filename: string) => Promise<void>;
  replacePhoto: (index: number, blob: Blob, filename: string) => Promise<void>;
  deletePhoto: (index: number) => Promise<void>;
  setPrimaryPhoto: (index: number) => Promise<void>;
  markNotificationRead: (id: number) => Promise<void>;
  markAllNotificationsRead: () => Promise<void>;
  clearAll: () => void;
}

const DEFAULT_SUBSCRIPTION: SubscriptionSummary = {
  planName: 'Membership Plan',
  status: 'ACTIVE',
  startDate: '—',
  expiryDate: '—',
  daysRemaining: 0,
  totalDays: 180,
};

const DEFAULT_COMPANY: CompanyDetails = {
  companyName: 'Padmashali Matrimony',
  phone: '',
  address: '',
  email: '',
  upiId: '',
  bitnologyUrl: 'https://bitnology.in',
  appDownloadLink: 'https://padmashalimatrimony.in/app',
};

const StoreContext = createContext<StoreState | null>(null);

function formatDate(raw: unknown): string {
  if (!raw) return '—';
  const d = new Date(String(raw));
  if (Number.isNaN(d.getTime())) return String(raw);
  return d.toLocaleDateString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

function formatHeightFromCm(cmRaw: unknown): string {
  const cm = Number(cmRaw);
  if (!cm || Number.isNaN(cm)) return '';
  const totalInches = Math.round(cm / 2.54);
  const feet = Math.floor(totalInches / 12);
  const inches = totalInches % 12;
  return `${feet} ft ${inches} in`;
}

function formatIncome(incRaw: unknown): string {
  if (incRaw === null || incRaw === undefined || incRaw === '') return '';
  const val = Number(incRaw);
  if (Number.isNaN(val)) return String(incRaw);
  return `₹${val.toLocaleString('en-IN')}`;
}

function computeAge(dobRaw: unknown): number {
  if (!dobRaw) return 24;
  const d = new Date(String(dobRaw));
  if (Number.isNaN(d.getTime())) return 24;
  const now = new Date();
  let age = now.getFullYear() - d.getFullYear();
  const m = now.getMonth() - d.getMonth();
  if (m < 0 || (m === 0 && now.getDate() < d.getDate())) age -= 1;
  return Math.max(18, age);
}

export function profileFromJson(json: Record<string, unknown>): ProfileModel {
  const address = (json.address as Record<string, unknown> | null) || {};
  const horoscope = (json.horoscope_details as Record<string, unknown> | null) || {};
  const family = (json.family_details as Record<string, unknown> | null) || {};
  const lifestyle = (json.lifestyle_details as Record<string, unknown> | null) || {};
  const prefs = (json.partner_preferences as Record<string, unknown> | null) || {};

  const imagesRaw = Array.isArray(json.images) ? json.images : [];
  const sortedImages = [...imagesRaw]
    .map((e) => (e || {}) as Record<string, unknown>)
    .sort((a, b) => Number(a.id || 0) - Number(b.id || 0));

  const photos: string[] = [];
  const photoIds: number[] = [];
  let primaryPhotoIndex = 0;

  sortedImages.forEach((img) => {
    const url = String(img.image_url || '').trim();
    if (url) {
      if (Boolean(img.is_primary)) primaryPhotoIndex = photos.length;
      photos.push(url);
      photoIds.push(Number(img.id));
    }
  });

  const genderStr = String(json.gender || '').toUpperCase();
  const role: UserRole = genderStr === 'GROOM' ? 'GROOM' : 'BRIDE';

  const rawBirthTime = String(horoscope.time_of_birth || '')
    .trim()
    .replace(/\b(AM|PM)(?:\s+\1)+\b/gi, (_, p1: string) => p1.toUpperCase());

  return {
    backendId: Number(json.id || 0),
    profileCode: String(json.profile_code || ''),
    fullName: String(json.full_name || ''),
    role,
    age: computeAge(json.date_of_birth),
    dob: json.date_of_birth ? formatDate(json.date_of_birth) : '',
    height: formatHeightFromCm(json.height_cm),
    maritalStatus: String(json.marital_status || ''),
    religion: String(json.religion || ''),
    caste: String(json.caste || ''),
    gotra: String(json.gotra || ''),
    community: String(json.community_details || ''),
    motherTongue: String(json.mother_tongue || ''),
    knownLanguages: String(json.known_languages || ''),
    timeOfBirth: rawBirthTime,
    placeOfBirth: String(horoscope.place_of_birth || ''),
    rashi: String(horoscope.rashi || ''),
    nativePlace: String(json.native_place || ''),
    phone: String(json.contact_number || ''),
    whatsappNumber: String(json.whatsapp_number || ''),
    addressLine: String(address.full_address || ''),
    city: String(address.city || ''),
    state: String(address.state || ''),
    country: String(address.country || ''),
    education: String(json.education || ''),
    institution: String(json.institution || ''),
    occupation: String(json.occupation || ''),
    employer: String(json.employer_or_business || ''),
    workLocation: String(json.work_location || ''),
    annualIncome: formatIncome(json.income),
    fatherName: String(family.father || ''),
    motherName: String(family.mother || ''),
    brothers: String(family.brothers || ''),
    brotherDetails: String(family.brother_details || ''),
    sisters: String(family.sisters || ''),
    sisterDetails: String(family.sister_details || ''),
    familyType: String(family.family_type_and_location || ''),
    familyLocation: String(family.family_notes || ''),
    instagramUrl: String(lifestyle.instagram_url || ''),
    facebookUrl: String(lifestyle.facebook_url || ''),
    partnerAgeRange: String(prefs.age_range || ''),
    partnerHeightRange: String(prefs.height_range || ''),
    partnerEducation: String(prefs.education || ''),
    partnerLocation: String(prefs.location || ''),
    aboutMe: String(json.about_me || ''),
    photos,
    photoIds,
    primaryPhotoIndex,
  };
}

function buildRequest(
  m: Record<string, unknown>,
  profile: ProfileModel
): MatchRequestModel {
  const statusStr = String(m.status || 'PENDING').toUpperCase() as RequestStatus;
  return {
    id: Number(m.id),
    profile,
    status: statusStr,
    requestDate: formatDate(m.request_date),
    responseDate: m.response_date ? formatDate(m.response_date) : null,
    rawRequestDate: String(m.request_date || ''),
    rawResponseDate: m.response_date ? String(m.response_date) : null,
  };
}

export const StoreProvider: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => {
  const [role, setRole] = useState<UserRole | null>(apiClient.role);
  const [currentUser, setCurrentUser] = useState<ProfileModel | null>(null);
  const [grooms, setGrooms] = useState<ProfileModel[]>([]);
  const [requests, setRequests] = useState<MatchRequestModel[]>([]);
  const [payments, setPayments] = useState<PaymentRecord[]>([]);
  const [notifications, setNotifications] = useState<NotificationItem[]>([]);
  const [subscription, setSubscription] =
    useState<SubscriptionSummary>(DEFAULT_SUBSCRIPTION);
  const [company, setCompany] = useState<CompanyDetails>(DEFAULT_COMPANY);
  const [isLoading, setIsLoading] = useState(false);
  const [isLoadingMoreGrooms, setIsLoadingMoreGrooms] = useState(false);
  const [hasMoreGrooms, setHasMoreGrooms] = useState(false);
  const [lastError, setLastError] = useState<string | null>(null);

  const loadAll = useCallback(async (userRole: UserRole) => {
    setRole(userRole);
    setIsLoading(true);
    setLastError(null);

    try {
      const [meRes, subsRes, paysRes, notifsRes, legalRes, roleRes1, roleRes2] =
        await Promise.all([
          apiClient.get<Record<string, unknown>>('/api/profiles/me'),
          apiClient.get<Record<string, unknown>[]>('/api/subscriptions/me'),
          apiClient.get<Record<string, unknown>[]>('/api/payments/my-payments'),
          apiClient.get<Record<string, unknown>[]>('/api/notifications', {
            limit: 50,
          }),
          apiClient.getPublicLegal().catch(() => ({} as Record<string, unknown>)),
          userRole === 'BRIDE'
            ? apiClient.get<Record<string, unknown>[]>('/api/bride/grooms', {
                limit: 50,
                skip: 0,
              })
            : apiClient.get<Record<string, unknown>[]>('/api/groom/assigned-brides'),
          userRole === 'BRIDE'
            ? apiClient.get<Record<string, unknown>[]>('/api/requests/my-requests')
            : Promise.resolve([]),
        ]);

      setCurrentUser(profileFromJson(meRes));

      // Subscription summary
      const subsList = Array.isArray(subsRes) ? subsRes : [];
      if (subsList.length > 0) {
        const latest = [...subsList].sort(
          (a, b) => Number(b.id || 0) - Number(a.id || 0)
        )[0];
        const startRaw = String(latest.start_date || '');
        const expRaw = String(latest.expiry_date || '');
        const startDt = new Date(startRaw);
        const expDt = new Date(expRaw);
        const now = new Date();
        const daysRemaining = Number.isNaN(expDt.getTime())
          ? 0
          : Math.max(
              0,
              Math.ceil((expDt.getTime() - now.getTime()) / 86400000)
            );
        const totalDays =
          !Number.isNaN(startDt.getTime()) && !Number.isNaN(expDt.getTime())
            ? Math.max(
                1,
                Math.round((expDt.getTime() - startDt.getTime()) / 86400000)
              )
            : 180;
        let subStatus: SubscriptionStatus = 'ACTIVE';
        const rawSubStatus = String(latest.status || '').toUpperCase();
        if (rawSubStatus === 'EXPIRED' || daysRemaining <= 0) {
          subStatus = 'EXPIRED';
        } else if (daysRemaining <= 10) {
          subStatus = 'EXPIRING_SOON';
        }
        setSubscription({
          planName: String(latest.plan_name || 'Membership Plan'),
          status: subStatus,
          startDate: formatDate(startRaw),
          expiryDate: formatDate(expRaw),
          daysRemaining,
          totalDays,
        });
      } else {
        setSubscription(DEFAULT_SUBSCRIPTION);
      }

      // Payments
      const paysList = Array.isArray(paysRes) ? paysRes : [];
      setPayments(
        paysList.map((p) => {
          const id = Number(p.id || 0);
          const dateTag = String(p.payment_date || '').replaceAll('-', '');
          return {
            id,
            receiptNumber: String(
              p.receipt_number || `RCPT-${dateTag}-${String(id).padStart(5, '0')}`
            ),
            amount: Number(p.amount || 0),
            paymentDate: formatDate(p.payment_date),
            paymentMode: String(p.payment_mode || ''),
            transactionReference: String(p.transaction_reference || ''),
            status: (String(p.payment_status || 'PAID').toUpperCase() as PaymentStatus),
            billGenerated: p.bill_generated === true,
            adminRemarks: String(p.admin_remarks || ''),
            subscriptionStart: formatDate(p.subscription_start),
            subscriptionExpiry: formatDate(p.subscription_expiry),
          };
        })
      );

      // Notifications
      const notifsList = Array.isArray(notifsRes) ? notifsRes : [];
      setNotifications(
        notifsList.map((n) => ({
          id: Number(n.id || 0),
          title: String(n.title || ''),
          message: String(n.message || ''),
          isRead: n.is_read === true,
          createdAt: formatDate(n.created_at),
        }))
      );

      // Company / legal details
      const comp = (legalRes.company as Record<string, unknown> | undefined) || {};
      const links = (legalRes.app_links as Record<string, unknown> | undefined) || {};
      setCompany({
        companyName: String(comp.company_name || 'Padmashali Matrimony'),
        phone: String(comp.contact_phone || ''),
        address: String(comp.address || ''),
        email: String(comp.contact_email || ''),
        upiId: String(comp.upi_id || ''),
        bitnologyUrl: String(links.bitnology_website_url || 'https://bitnology.in'),
        appDownloadLink: String(
          links.app_download_link || 'https://padmashalimatrimony.in/app'
        ),
      });

      if (userRole === 'BRIDE') {
        const groomsRaw = Array.isArray(roleRes1) ? roleRes1 : [];
        setHasMoreGrooms(groomsRaw.length >= 50);
        const mappedGrooms = groomsRaw
          .map((e) => profileFromJson(e))
          .sort((a, b) =>
            a.fullName.toLowerCase().localeCompare(b.fullName.toLowerCase())
          );
        setGrooms(mappedGrooms);

        const groomById = new Map<number, ProfileModel>();
        mappedGrooms.forEach((g) => groomById.set(g.backendId, g));

        const reqMaps = Array.isArray(roleRes2) ? roleRes2 : [];
        const missingIds = Array.from(
          new Set(
            reqMaps
              .map((m) => Number(m.groom_profile_id))
              .filter((id) => id && !groomById.has(id))
          )
        );
        if (missingIds.length > 0) {
          await Promise.all(
            missingIds.map(async (id) => {
              try {
                const detail = await apiClient.get<Record<string, unknown>>(
                  `/api/bride/grooms/${id}`
                );
                groomById.set(id, profileFromJson(detail));
              } catch {
                // ignore unavailable profile
              }
            })
          );
        }

        const builtReqs: MatchRequestModel[] = [];
        reqMaps.forEach((m) => {
          const target = groomById.get(Number(m.groom_profile_id));
          if (target) builtReqs.push(buildRequest(m, target));
        });
        builtReqs.sort((a, b) =>
          a.profile.fullName
            .toLowerCase()
            .localeCompare(b.profile.fullName.toLowerCase())
        );
        setRequests(builtReqs);
      } else {
        setGrooms([]);
        setHasMoreGrooms(false);
        const reqMaps = Array.isArray(roleRes1) ? roleRes1 : [];
        const fetched = await Promise.all(
          reqMaps.map(async (m) => {
            const brideId = Number(m.bride_profile_id);
            if (!brideId) return null;
            try {
              const detail = await apiClient.get<Record<string, unknown>>(
                `/api/groom/assigned-brides/${brideId}`
              );
              return buildRequest(m, profileFromJson(detail));
            } catch {
              return null;
            }
          })
        );
        const valid = fetched
          .filter((x): x is MatchRequestModel => x !== null)
          .sort((a, b) =>
            a.profile.fullName
              .toLowerCase()
              .localeCompare(b.profile.fullName.toLowerCase())
          );
        setRequests(valid);
      }
    } catch (e) {
      setLastError(e instanceof Error ? e.message : String(e));
    } finally {
      setIsLoading(false);
    }
  }, []);

  const loadMoreGrooms = useCallback(async () => {
    if (role !== 'BRIDE' || isLoadingMoreGrooms || !hasMoreGrooms) return;
    setIsLoadingMoreGrooms(true);
    try {
      const more = await apiClient.get<Record<string, unknown>[]>(
        '/api/bride/grooms',
        { limit: 50, skip: grooms.length }
      );
      setHasMoreGrooms(more.length >= 50);
      const mapped = more.map((e) => profileFromJson(e));
      setGrooms((prev) => {
        const seen = new Set(prev.map((p) => p.backendId));
        const merged = [...prev];
        mapped.forEach((p) => {
          if (!seen.has(p.backendId)) merged.push(p);
        });
        return merged.sort((a, b) =>
          a.fullName.toLowerCase().localeCompare(b.fullName.toLowerCase())
        );
      });
    } finally {
      setIsLoadingMoreGrooms(false);
    }
  }, [role, isLoadingMoreGrooms, hasMoreGrooms, grooms.length]);

  const sendMatchRequest = useCallback(
    async (groomId: number) => {
      await apiClient.post('/api/requests', { groom_profile_id: groomId });
      if (role) await loadAll(role);
    },
    [role, loadAll]
  );

  const respondMatchRequest = useCallback(
    async (requestId: number, action: 'ACCEPT' | 'REJECT') => {
      await apiClient.patch(`/api/requests/${requestId}/respond`, { action });
      if (role) await loadAll(role);
    },
    [role, loadAll]
  );

  const patchMyProfile = useCallback(
    async (payload: Record<string, unknown>) => {
      const resp = await apiClient.patch<Record<string, unknown>>(
        '/api/profiles/me',
        payload
      );
      const updated = profileFromJson(resp);
      setCurrentUser(updated);
      return updated;
    },
    []
  );

  const refreshMe = useCallback(async () => {
    const resp = await apiClient.get<Record<string, unknown>>('/api/profiles/me');
    setCurrentUser(profileFromJson(resp));
  }, []);

  const uploadPhoto = useCallback(
    async (blob: Blob, filename: string) => {
      if (!currentUser) return;
      await apiClient.uploadImage(
        'POST',
        `/api/profiles/${currentUser.backendId}/images`,
        blob,
        filename
      );
      await refreshMe();
    },
    [currentUser, refreshMe]
  );

  const replacePhoto = useCallback(
    async (index: number, blob: Blob, filename: string) => {
      if (!currentUser) return;
      const imageId = currentUser.photoIds[index];
      if (!imageId) return;
      await apiClient.uploadImage(
        'PUT',
        `/api/profiles/${currentUser.backendId}/images/${imageId}`,
        blob,
        filename
      );
      await refreshMe();
    },
    [currentUser, refreshMe]
  );

  const deletePhoto = useCallback(
    async (index: number) => {
      if (!currentUser) return;
      const imageId = currentUser.photoIds[index];
      if (!imageId) return;
      await apiClient.del(
        `/api/profiles/${currentUser.backendId}/images/${imageId}`
      );
      await refreshMe();
    },
    [currentUser, refreshMe]
  );

  const setPrimaryPhoto = useCallback(
    async (index: number) => {
      if (!currentUser) return;
      const imageId = currentUser.photoIds[index];
      if (!imageId) return;
      await apiClient.patch(
        `/api/profiles/${currentUser.backendId}/images/${imageId}/primary`
      );
      setCurrentUser((prev) =>
        prev ? { ...prev, primaryPhotoIndex: index } : prev
      );
      await refreshMe();
    },
    [currentUser, refreshMe]
  );

  const markNotificationRead = useCallback(async (id: number) => {
    await apiClient.patch(`/api/notifications/${id}/read`);
    setNotifications((prev) =>
      prev.map((n) => (n.id === id ? { ...n, isRead: true } : n))
    );
  }, []);

  const markAllNotificationsRead = useCallback(async () => {
    const unread = notifications.filter((n) => !n.isRead);
    await Promise.all(
      unread.map((n) => apiClient.patch(`/api/notifications/${n.id}/read`))
    );
    setNotifications((prev) => prev.map((n) => ({ ...n, isRead: true })));
  }, [notifications]);

  const clearAll = useCallback(() => {
    setRole(null);
    setCurrentUser(null);
    setGrooms([]);
    setRequests([]);
    setPayments([]);
    setNotifications([]);
    setSubscription(DEFAULT_SUBSCRIPTION);
    setLastError(null);
  }, []);

  return (
    <StoreContext.Provider
      value={{
        role,
        currentUser,
        grooms,
        requests,
        payments,
        notifications,
        subscription,
        company,
        isLoading,
        isLoadingMoreGrooms,
        hasMoreGrooms,
        lastError,
        loadAll,
        loadMoreGrooms,
        sendMatchRequest,
        respondMatchRequest,
        patchMyProfile,
        uploadPhoto,
        replacePhoto,
        deletePhoto,
        setPrimaryPhoto,
        markNotificationRead,
        markAllNotificationsRead,
        clearAll,
      }}
    >
      {children}
    </StoreContext.Provider>
  );
};

export function useStore(): StoreState {
  const ctx = useContext(StoreContext);
  if (!ctx) throw new Error('useStore must be used inside StoreProvider');
  return ctx;
}
