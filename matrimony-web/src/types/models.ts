export type UserRole = 'BRIDE' | 'GROOM';

export type RequestStatus =
  | 'ADMIN_PENDING'
  | 'PENDING'
  | 'ACCEPTED'
  | 'REJECTED'
  | 'CANCELLED';

export type PaymentStatus = 'PAID' | 'PARTIAL' | 'UNPAID' | 'REFUNDED';

export type SubscriptionStatus = 'ACTIVE' | 'EXPIRING_SOON' | 'EXPIRED';

export interface ProfileModel {
  backendId: number;
  profileCode: string;
  fullName: string;
  role: UserRole;
  age: number;
  dob: string;
  height: string;
  maritalStatus: string;
  religion: string;
  caste: string;
  gotra: string;
  community: string;
  motherTongue: string;
  knownLanguages: string;
  timeOfBirth: string;
  placeOfBirth: string;
  rashi: string;
  nativePlace: string;
  phone: string;
  whatsappNumber: string;
  addressLine: string;
  city: string;
  state: string;
  country: string;
  education: string;
  institution: string;
  occupation: string;
  employer: string;
  workLocation: string;
  annualIncome: string;
  fatherName: string;
  motherName: string;
  brothers: string;
  brotherDetails: string;
  sisters: string;
  sisterDetails: string;
  familyType: string;
  familyLocation: string;
  instagramUrl: string;
  facebookUrl: string;
  partnerAgeRange: string;
  partnerHeightRange: string;
  partnerEducation: string;
  partnerLocation: string;
  aboutMe: string;
  photos: string[];
  photoIds: number[];
  primaryPhotoIndex: number;
}

export interface MatchRequestModel {
  id: number;
  profile: ProfileModel;
  status: RequestStatus;
  requestDate: string;
  responseDate: string | null;
  rawRequestDate: string;
  rawResponseDate: string | null;
}

export interface PaymentRecord {
  id: number;
  receiptNumber: string;
  amount: number;
  paymentDate: string;
  paymentMode: string;
  transactionReference: string;
  status: PaymentStatus;
  billGenerated: boolean;
  adminRemarks: string;
  subscriptionStart: string;
  subscriptionExpiry: string;
}

export interface NotificationItem {
  id: number;
  title: string;
  message: string;
  isRead: boolean;
  createdAt: string;
}

export interface SubscriptionSummary {
  planName: string;
  status: SubscriptionStatus;
  startDate: string;
  expiryDate: string;
  daysRemaining: number;
  totalDays: number;
}

export interface CompanyDetails {
  companyName: string;
  phone: string;
  address: string;
  email: string;
  upiId: string;
  bitnologyUrl: string;
  appDownloadLink: string;
}
