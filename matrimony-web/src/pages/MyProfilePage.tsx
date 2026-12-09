import React, { useRef, useState } from 'react';
import {
  Edit3,
  ExternalLink,
  FileText,
  Star,
  Trash2,
  Upload,
  User,
} from 'lucide-react';
import { useLanguage } from '../services/i18n';
import { useStore } from '../services/store';
import { ConfirmModal, FullScreenGalleryModal } from '../components/Common';

const MAX_PHOTO_BYTES = 8 * 1024 * 1024;

const RASHI_OPTIONS = [
  'Mesha (Aries)',
  'Vrishabha (Taurus)',
  'Mithuna (Gemini)',
  'Karka (Cancer)',
  'Simha (Leo)',
  'Kanya (Virgo)',
  'Tula (Libra)',
  'Vrishchika (Scorpio)',
  'Dhanu (Sagittarius)',
  'Makara (Capricorn)',
  'Kumbha (Aquarius)',
  'Meena (Pisces)',
  'Unknown',
];

const MOTHER_TONGUE_OPTIONS = [
  'Telugu',
  'Marathi',
  'Hindi',
  'Kannada',
  'Tamil',
  'English',
  'Other',
];

const ProfileBlock: React.FC<{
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
          color: '#0C4A6E',
        }}
      >
        {tr(title).toUpperCase()}
      </div>
      <div style={{ padding: '4px 16px' }}>
        {rows.map(([k, v], i) => (
          <React.Fragment key={k}>
            {i > 0 && <hr className="dashed-divider" />}
            <div style={{ display: 'flex', gap: 12, padding: '11px 0', fontSize: 13.5 }}>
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

export const MyProfilePage: React.FC<{
  onToast: (msg: string) => void;
}> = ({ onToast }) => {
  const { tr } = useLanguage();
  const {
    currentUser: p,
    uploadPhoto,
    replacePhoto,
    deletePhoto,
    setPrimaryPhoto,
    patchMyProfile,
  } = useStore();

  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const [uploadTarget, setUploadTarget] = useState<{ mode: 'upload' | 'replace'; index: number } | null>(null);
  const [pendingBiodata, setPendingBiodata] = useState<{ file: File; index: number | null } | null>(null);
  const [deleteIndex, setDeleteIndex] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);
  const [gallery, setGallery] = useState<{ images: string[]; index: number; title: string } | null>(null);
  const [editing, setEditing] = useState(false);

  // Edit form state
  const [feet, setFeet] = useState(5);
  const [inches, setInches] = useState(5);
  const [maritalStatus, setMaritalStatus] = useState('');
  const [motherTongue, setMotherTongue] = useState('Telugu');
  const [customMotherTongue, setCustomMotherTongue] = useState('');
  const [knownLanguages, setKnownLanguages] = useState('');
  const [religion, setReligion] = useState('');
  const [caste, setCaste] = useState('');
  const [gotra, setGotra] = useState('');
  const [timeOfBirth, setTimeOfBirth] = useState('');
  const [placeOfBirth, setPlaceOfBirth] = useState('');
  const [rashi, setRashi] = useState('');
  const [education, setEducation] = useState('');
  const [institution, setInstitution] = useState('');
  const [occupation, setOccupation] = useState('');
  const [employer, setEmployer] = useState('');
  const [workLocation, setWorkLocation] = useState('');
  const [income, setIncome] = useState('');
  const [fatherName, setFatherName] = useState('');
  const [motherName, setMotherName] = useState('');
  const [brothers, setBrothers] = useState('0');
  const [brotherDetails, setBrotherDetails] = useState('');
  const [sisters, setSisters] = useState('0');
  const [sisterDetails, setSisterDetails] = useState('');
  const [addressLine, setAddressLine] = useState('');
  const [city, setCity] = useState('');
  const [stateVal, setStateVal] = useState('');
  const [country, setCountry] = useState('');
  const [instagramUrl, setInstagramUrl] = useState('');
  const [facebookUrl, setFacebookUrl] = useState('');

  if (!p) return null;

  const hasBiodata = p.photos.length > 0;
  const biodataUrl = hasBiodata ? p.photos[0] : '';
  const personalPhotos = p.photos.length > 1 ? p.photos.slice(1) : [];

  const openEdit = () => {
    const m = p.height.match(/(\d+)\s*ft\s*(\d+)/i);
    setFeet(m ? Number(m[1]) : 5);
    setInches(m ? Number(m[2]) : 5);
    setMaritalStatus(p.maritalStatus || 'Never Married');
    const rawMt = p.motherTongue.trim();
    const knownMt = !rawMt || (MOTHER_TONGUE_OPTIONS.includes(rawMt) && rawMt !== 'Other');
    setMotherTongue(knownMt ? rawMt || 'Telugu' : 'Other');
    setCustomMotherTongue(knownMt ? '' : rawMt);
    setKnownLanguages(p.knownLanguages);
    setReligion(p.religion);
    setCaste(p.caste);
    setGotra(p.gotra);
    setTimeOfBirth(p.timeOfBirth);
    setPlaceOfBirth(p.placeOfBirth);
    setRashi(p.rashi);
    setEducation(p.education);
    setInstitution(p.institution);
    setOccupation(p.occupation);
    setEmployer(p.employer);
    setWorkLocation(p.workLocation);
    setIncome(p.annualIncome.replace(/[^0-9.]/g, ''));
    setFatherName(p.fatherName);
    setMotherName(p.motherName);
    setBrothers(p.brothers || '0');
    setBrotherDetails(p.brotherDetails);
    setSisters(p.sisters || '0');
    setSisterDetails(p.sisterDetails);
    setAddressLine(p.addressLine);
    setCity(p.city);
    setStateVal(p.state);
    setCountry(p.country);
    setInstagramUrl(p.instagramUrl);
    setFacebookUrl(p.facebookUrl);
    setEditing(true);
  };

  const triggerPick = (mode: 'upload' | 'replace', index: number) => {
    setUploadTarget({ mode, index });
    fileInputRef.current?.click();
  };

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = '';
    if (!file || !uploadTarget) return;
    if (file.size > MAX_PHOTO_BYTES) {
      onToast('Image must be smaller than 8 MB.');
      return;
    }

    // Slot 0 (Biodata) always asks confirmation modal before saving
    if (uploadTarget.index === 0) {
      setPendingBiodata({
        file,
        index: uploadTarget.mode === 'replace' ? 0 : null,
      });
      return;
    }

    setBusy(true);
    try {
      if (uploadTarget.mode === 'replace') {
        await replacePhoto(uploadTarget.index, file, file.name);
        onToast('Photo replaced successfully.');
      } else {
        await uploadPhoto(file, file.name);
        onToast('Photo uploaded successfully.');
      }
    } catch (err) {
      onToast(err instanceof Error ? err.message : 'Upload failed');
    } finally {
      setBusy(false);
    }
  };

  const handleSaveEdit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    if (income && (Number.isNaN(Number(income)) || Number(income) < 0)) {
      onToast('Enter a valid non-negative income.');
      return;
    }
    const validateUrl = (u: string) => {
      if (!u.trim()) return true;
      try {
        const parsed = new URL(u.trim());
        return parsed.protocol === 'http:' || parsed.protocol === 'https:';
      } catch {
        return false;
      }
    };
    if (!validateUrl(instagramUrl) || !validateUrl(facebookUrl)) {
      onToast('Social links must start with http:// or https://');
      return;
    }

    setBusy(true);
    try {
      const heightCm = Math.round((feet * 12 + inches) * 2.54);
      await patchMyProfile({
        height_cm: heightCm,
        marital_status: maritalStatus.trim() || null,
        mother_tongue:
          motherTongue === 'Other'
            ? customMotherTongue.trim() || null
            : motherTongue.trim() || null,
        known_languages: knownLanguages.trim() || null,
        religion: religion.trim() || null,
        caste: caste.trim() || null,
        gotra: gotra.trim() || null,
        education: education.trim() || null,
        institution: institution.trim() || null,
        occupation: occupation.trim() || null,
        employer_or_business: employer.trim() || null,
        work_location: workLocation.trim() || null,
        ...(income.trim() ? { income: Number(income.trim()) } : {}),
        horoscope_details: {
          time_of_birth: timeOfBirth.trim(),
          place_of_birth: placeOfBirth.trim(),
          rashi: rashi.trim(),
        },
        family_details: {
          father: fatherName.trim(),
          mother: motherName.trim(),
          brothers: brothers.trim(),
          brother_details: brotherDetails.trim(),
          sisters: sisters.trim(),
          sister_details: sisterDetails.trim(),
          ...(p.familyType ? { family_type_and_location: p.familyType } : {}),
          ...(p.familyLocation ? { family_notes: p.familyLocation } : {}),
        },
        lifestyle_details: {
          instagram_url: instagramUrl.trim(),
          facebook_url: facebookUrl.trim(),
        },
        address: {
          full_address: addressLine.trim(),
          city: city.trim(),
          state: stateVal.trim(),
          country: country.trim(),
        },
      });
      setEditing(false);
      onToast('Profile updated successfully.');
    } catch (err) {
      onToast(err instanceof Error ? err.message : 'Failed to update profile');
    } finally {
      setBusy(false);
    }
  };

  if (editing) {
    return (
      <form
        onSubmit={handleSaveEdit}
        style={{ maxWidth: 820, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: 14 }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <h2 style={{ margin: 0, fontSize: 20, color: '#0C4A6E' }}>Edit My Profile</h2>
          <div style={{ display: 'flex', gap: 8 }}>
            <button type="button" className="btn btn-outline" onClick={() => setEditing(false)}>
              {tr('Cancel')}
            </button>
            <button type="submit" className="btn btn-primary" disabled={busy}>
              {busy ? '...' : tr('Save')}
            </button>
          </div>
        </div>

        <div className="card" style={{ padding: 18, display: 'grid', gap: 12 }}>
          <h3 style={{ margin: 0, fontSize: 15, color: '#0284C7' }}>{tr('1. Basic Details')}</h3>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <div>
              <label style={{ fontSize: 12, fontWeight: 600 }}>Height (Feet)</label>
              <select className="input-field" value={feet} onChange={(e) => setFeet(Number(e.target.value))}>
                {[4, 5, 6, 7].map((f) => <option key={f} value={f}>{f} ft</option>)}
              </select>
            </div>
            <div>
              <label style={{ fontSize: 12, fontWeight: 600 }}>Height (Inches)</label>
              <select className="input-field" value={inches} onChange={(e) => setInches(Number(e.target.value))}>
                {Array.from({ length: 12 }, (_, i) => i).map((i) => (
                  <option key={i} value={i}>{i} in</option>
                ))}
              </select>
            </div>
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <div>
              <label style={{ fontSize: 12, fontWeight: 600 }}>{tr('Marital Status')}</label>
              <select className="input-field" value={maritalStatus} onChange={(e) => setMaritalStatus(e.target.value)}>
                {['Never Married', 'Divorced', 'Widowed', 'Awaiting divorce'].map((o) => (
                  <option key={o} value={o}>{o}</option>
                ))}
              </select>
            </div>
            <div>
              <label style={{ fontSize: 12, fontWeight: 600 }}>{tr('Mother Tongue')}</label>
              <select className="input-field" value={motherTongue} onChange={(e) => setMotherTongue(e.target.value)}>
                {MOTHER_TONGUE_OPTIONS.map((o) => <option key={o} value={o}>{o}</option>)}
              </select>
            </div>
          </div>
          {motherTongue === 'Other' && (
            <input
              className="input-field"
              placeholder="Enter Mother Tongue"
              value={customMotherTongue}
              onChange={(e) => setCustomMotherTongue(e.target.value)}
            />
          )}
          <div>
            <label style={{ fontSize: 12, fontWeight: 600 }}>{tr('Known Languages')}</label>
            <input className="input-field" value={knownLanguages} onChange={(e) => setKnownLanguages(e.target.value)} />
          </div>
        </div>

        <div className="card" style={{ padding: 18, display: 'grid', gap: 12 }}>
          <h3 style={{ margin: 0, fontSize: 15, color: '#0284C7' }}>{tr('2. Community')} & {tr('3. Horoscope')}</h3>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
            <input className="input-field" placeholder="Religion" value={religion} onChange={(e) => setReligion(e.target.value)} />
            <input className="input-field" placeholder="Caste" value={caste} onChange={(e) => setCaste(e.target.value)} />
            <input className="input-field" placeholder="Gotra" value={gotra} onChange={(e) => setGotra(e.target.value)} />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
            <input className="input-field" placeholder="Time of Birth" value={timeOfBirth} onChange={(e) => setTimeOfBirth(e.target.value)} />
            <input className="input-field" placeholder="Place of Birth" value={placeOfBirth} onChange={(e) => setPlaceOfBirth(e.target.value)} />
            <select className="input-field" value={RASHI_OPTIONS.includes(rashi) ? rashi : ''} onChange={(e) => setRashi(e.target.value)}>
              <option value="">Select Rashi</option>
              {RASHI_OPTIONS.map((r) => <option key={r} value={r}>{r}</option>)}
            </select>
          </div>
        </div>

        <div className="card" style={{ padding: 18, display: 'grid', gap: 12 }}>
          <h3 style={{ margin: 0, fontSize: 15, color: '#0284C7' }}>{tr('4. Education & Career')}</h3>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <input className="input-field" placeholder="Qualification" value={education} onChange={(e) => setEducation(e.target.value)} />
            <input className="input-field" placeholder="Institution" value={institution} onChange={(e) => setInstitution(e.target.value)} />
            <input className="input-field" placeholder="Occupation" value={occupation} onChange={(e) => setOccupation(e.target.value)} />
            <input className="input-field" placeholder="Company" value={employer} onChange={(e) => setEmployer(e.target.value)} />
            <input className="input-field" placeholder="Work Location" value={workLocation} onChange={(e) => setWorkLocation(e.target.value)} />
            <input className="input-field" type="number" min={0} placeholder="Annual Income (INR)" value={income} onChange={(e) => setIncome(e.target.value)} />
          </div>
        </div>

        <div className="card" style={{ padding: 18, display: 'grid', gap: 12 }}>
          <h3 style={{ margin: 0, fontSize: 15, color: '#0284C7' }}>{tr('5. Family')}</h3>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <input className="input-field" placeholder="Father" value={fatherName} onChange={(e) => setFatherName(e.target.value)} />
            <input className="input-field" placeholder="Mother" value={motherName} onChange={(e) => setMotherName(e.target.value)} />
            <input className="input-field" type="number" min={0} max={20} placeholder="Brothers" value={brothers} onChange={(e) => setBrothers(e.target.value)} />
            <input className="input-field" placeholder="Brother Details" value={brotherDetails} onChange={(e) => setBrotherDetails(e.target.value)} />
            <input className="input-field" type="number" min={0} max={20} placeholder="Sisters" value={sisters} onChange={(e) => setSisters(e.target.value)} />
            <input className="input-field" placeholder="Sister Details" value={sisterDetails} onChange={(e) => setSisterDetails(e.target.value)} />
          </div>
        </div>

        <div className="card" style={{ padding: 18, display: 'grid', gap: 12 }}>
          <h3 style={{ margin: 0, fontSize: 15, color: '#0284C7' }}>{tr('6. Contact & Address')} & {tr('7. Social Profiles')}</h3>
          <input className="input-field" placeholder="Address" value={addressLine} onChange={(e) => setAddressLine(e.target.value)} />
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
            <input className="input-field" placeholder="City" value={city} onChange={(e) => setCity(e.target.value)} />
            <input className="input-field" placeholder="State" value={stateVal} onChange={(e) => setStateVal(e.target.value)} />
            <input className="input-field" placeholder="Country" value={country} onChange={(e) => setCountry(e.target.value)} />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <input className="input-field" placeholder="Instagram URL (https://...)" value={instagramUrl} onChange={(e) => setInstagramUrl(e.target.value)} />
            <input className="input-field" placeholder="Facebook URL (https://...)" value={facebookUrl} onChange={(e) => setFacebookUrl(e.target.value)} />
          </div>
        </div>
      </form>
    );
  }

  return (
    <div style={{ maxWidth: 820, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: 14 }}>
      <input
        ref={fileInputRef}
        type="file"
        accept="image/*"
        style={{ display: 'none' }}
        onChange={handleFileChange}
      />

      {/* Profile Header Card */}
      <div className="card" style={{ padding: 18, display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 16 }}>
        <div
          style={{
            width: 76,
            height: 76,
            borderRadius: 20,
            background: '#E0F2FE',
            overflow: 'hidden',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            flexShrink: 0,
          }}
        >
          {personalPhotos[0] || biodataUrl ? (
            <img
              src={personalPhotos[0] || biodataUrl}
              alt={p.fullName}
              style={{ width: '100%', height: '100%', objectFit: 'cover', objectPosition: 'top center' }}
            />
          ) : (
            <User size={36} color="#0284C7" />
          )}
        </div>
        <div style={{ flex: 1, minWidth: 180 }}>
          <h2 style={{ margin: 0, fontSize: 20, fontWeight: 800 }}>{p.fullName}</h2>
          <div style={{ fontSize: 13, color: '#64748B', marginTop: 4 }}>
            {p.profileCode} {p.city ? `• ${p.city}` : ''}
          </div>
        </div>
        <button type="button" className="btn btn-primary" onClick={openEdit}>
          <Edit3 size={16} />
          <span>Edit Profile</span>
        </button>
      </div>

      {/* Separate Biodata Card */}
      <div className="card" style={{ padding: 16 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
          <span style={{ fontWeight: 700, fontSize: 16 }}>{tr('Biodata')}</span>
          <button
            type="button"
            className="btn btn-outline"
            disabled={busy}
            onClick={() => triggerPick(hasBiodata ? 'replace' : 'upload', 0)}
            style={{ padding: '6px 12px', fontSize: 13 }}
          >
            <Upload size={15} />
            <span>{hasBiodata ? tr('Replace') : tr('Upload')}</span>
          </button>
        </div>
        <div
          onClick={() =>
            hasBiodata &&
            setGallery({ images: [biodataUrl], index: 0, title: tr('Biodata') })
          }
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 14,
            padding: 12,
            borderRadius: 12,
            background: '#F4FAFF',
            border: '1px solid #BAE6FD',
            cursor: hasBiodata ? 'pointer' : 'default',
          }}
        >
          {hasBiodata ? (
            <img
              src={biodataUrl}
              alt="Biodata"
              style={{ width: 64, height: 84, objectFit: 'cover', borderRadius: 8 }}
            />
          ) : (
            <div style={{ width: 64, height: 84, borderRadius: 8, background: '#E0F2FE', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              <FileText size={28} color="#0284C7" />
            </div>
          )}
          <div>
            <div style={{ fontWeight: 700, fontSize: 14 }}>{tr('Biodata Document')}</div>
            <div style={{ fontSize: 12, color: '#64748B', marginTop: 3 }}>
              {hasBiodata ? 'Tap to view full screen' : 'Upload your biodata card image'}
            </div>
          </div>
        </div>
      </div>

      {/* Personal Photos Section (up to 3) */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <span style={{ fontWeight: 700, fontSize: 16, color: '#0F172A' }}>
            My Photo Gallery ({personalPhotos.length}/3)
          </span>
          {p.photos.length < 4 && (
            <button
              type="button"
              disabled={busy}
              onClick={() => triggerPick('upload', p.photos.length)}
              style={{
                background: 'none',
                border: 0,
                cursor: 'pointer',
                color: '#0284C7',
                fontWeight: 700,
                fontSize: 13.5,
                display: 'inline-flex',
                alignItems: 'center',
                gap: 5,
              }}
            >
              <Upload size={15} />
              <span>Add Photo</span>
            </button>
          )}
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, minmax(0, 1fr))', gap: 12 }}>
          {[0, 1, 2].map((slotIdx) => {
            const url = personalPhotos[slotIdx];
            const label = slotIdx === 0 ? 'Profile Image' : 'Personal Image';
            if (!url) {
              return (
                <div
                  key={`empty-${slotIdx}`}
                  style={{
                    borderRadius: 12,
                    border: '1px solid #E2E8F0',
                    background: '#ffffff',
                    overflow: 'hidden',
                    display: 'flex',
                    flexDirection: 'column',
                  }}
                >
                  <div
                    style={{
                      padding: '6px 8px',
                      textAlign: 'center',
                      fontSize: 12,
                      fontWeight: 700,
                      color: '#0284C7',
                      background: '#F8FAFC',
                      borderBottom: '1px solid #E2E8F0',
                    }}
                  >
                    {label}
                  </div>
                  <button
                    type="button"
                    disabled={busy}
                    onClick={() => triggerPick('upload', p.photos.length)}
                    style={{
                      flex: 1,
                      minHeight: 150,
                      margin: 10,
                      borderRadius: 10,
                      border: '1.5px dashed #BAE6FD',
                      background: '#F4FAFF',
                      color: '#0284C7',
                      cursor: 'pointer',
                      display: 'flex',
                      flexDirection: 'column',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: 6,
                      fontSize: 12,
                      fontWeight: 600,
                    }}
                  >
                    <Upload size={20} />
                    <span>Add Photo</span>
                  </button>
                </div>
              );
            }

            const actualIdx = slotIdx + 1;
            const isPrimary = p.primaryPhotoIndex === actualIdx;
            return (
              <div
                key={url}
                style={{
                  borderRadius: 12,
                  border: `1.5px solid ${isPrimary ? '#0284C7' : '#E2E8F0'}`,
                  overflow: 'hidden',
                  background: '#fff',
                  display: 'flex',
                  flexDirection: 'column',
                }}
              >
                <div
                  style={{
                    padding: '6px 8px',
                    textAlign: 'center',
                    fontSize: 12,
                    fontWeight: 700,
                    color: '#0284C7',
                    background: '#F8FAFC',
                    borderBottom: '1px solid #E2E8F0',
                  }}
                >
                  {label}
                </div>
                <img
                  src={url}
                  alt={`Photo ${slotIdx + 1}`}
                  onClick={() =>
                    setGallery({ images: personalPhotos, index: slotIdx, title: p.fullName })
                  }
                  style={{
                    width: '100%',
                    height: 150,
                    objectFit: 'cover',
                    objectPosition: 'top center',
                    cursor: 'pointer',
                    display: 'block',
                  }}
                />
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '6px 8px', fontSize: 11.5 }}>
                  <button
                    type="button"
                    disabled={isPrimary || busy}
                    onClick={async () => {
                      setBusy(true);
                      try {
                        await setPrimaryPhoto(actualIdx);
                        onToast('Primary photo updated.');
                      } catch (err) {
                        onToast(err instanceof Error ? err.message : 'Failed to set primary photo');
                      } finally {
                        setBusy(false);
                      }
                    }}
                    style={{
                      background: 'none',
                      border: 0,
                      cursor: isPrimary ? 'default' : 'pointer',
                      color: isPrimary ? '#0284C7' : '#64748B',
                      fontWeight: 700,
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: 4,
                      padding: 0,
                    }}
                  >
                    <Star size={13} fill={isPrimary ? '#0284C7' : 'none'} />
                    <span>{isPrimary ? tr('Primary') : tr('Set Primary')}</span>
                  </button>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <button
                      type="button"
                      title={tr('Replace')}
                      disabled={busy}
                      onClick={() => triggerPick('replace', actualIdx)}
                      style={{ background: 'none', border: 0, cursor: 'pointer', color: '#0284C7', padding: 2 }}
                    >
                      <Edit3 size={14} />
                    </button>
                    <button
                      type="button"
                      title={tr('Delete')}
                      disabled={busy || p.photos.length <= 2}
                      onClick={() => setDeleteIndex(actualIdx)}
                      style={{
                        background: 'none',
                        border: 0,
                        cursor: p.photos.length <= 2 ? 'not-allowed' : 'pointer',
                        color: p.photos.length <= 2 ? '#CBD5E1' : '#DC2626',
                        padding: 2,
                      }}
                    >
                      <Trash2 size={14} />
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      <ProfileBlock
        title="1. Basic Details"
        rows={[
          ['Name', p.fullName],
          ['Gender', p.role === 'BRIDE' ? 'Bride' : 'Groom'],
          ['Date of Birth', p.dob ? `${p.dob} (${p.age} yrs)` : `${p.age} yrs`],
          ['Height', p.height],
          ['Marital Status', p.maritalStatus],
          ['Mother Tongue', p.motherTongue],
          ['Known Languages', p.knownLanguages],
        ]}
      />
      <ProfileBlock
        title="2. Community"
        rows={[
          ['Religion', p.religion],
          ['Caste', p.caste],
          ['Gotra', p.gotra],
        ]}
      />
      <ProfileBlock
        title="3. Horoscope"
        rows={[
          ['Time of Birth', p.timeOfBirth],
          ['Place of Birth', p.placeOfBirth],
          ['Rashi', p.rashi],
        ]}
      />
      <ProfileBlock
        title="4. Education & Career"
        rows={[
          ['Qualification', p.education],
          ['Occupation', p.occupation],
          ['Company', p.employer],
          ['Annual Income', p.annualIncome],
        ]}
      />
      <ProfileBlock
        title="5. Family"
        rows={[
          ['Father', p.fatherName],
          ['Mother', p.motherName],
          ['Brothers', p.brothers],
          ['Brother Details', p.brotherDetails],
          ['Sisters', p.sisters],
          ['Sister Details', p.sisterDetails],
        ]}
      />
      <ProfileBlock
        title="6. Contact & Address"
        rows={[
          ['Mobile Number', p.phone],
          ['WhatsApp Number', p.whatsappNumber],
          ['Address', p.addressLine],
          ['City', p.city],
          ['State', p.state],
          ['Country', p.country],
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
          {p.instagramUrl || p.facebookUrl ? (
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
              {p.instagramUrl && (
                <a href={p.instagramUrl} target="_blank" rel="noreferrer" className="btn btn-outline" style={{ textDecoration: 'none' }}>
                  <span>Instagram</span>
                  <ExternalLink size={14} />
                </a>
              )}
              {p.facebookUrl && (
                <a href={p.facebookUrl} target="_blank" rel="noreferrer" className="btn btn-outline" style={{ textDecoration: 'none' }}>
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
        open={pendingBiodata !== null}
        title="Save Biodata Changes?"
        message="Are you sure you want to save this biodata image?"
        confirmLabel="Save"
        busy={busy}
        onCancel={() => setPendingBiodata(null)}
        onConfirm={async () => {
          if (!pendingBiodata) return;
          setBusy(true);
          try {
            if (pendingBiodata.index !== null) {
              await replacePhoto(
                pendingBiodata.index,
                pendingBiodata.file,
                pendingBiodata.file.name
              );
            } else {
              await uploadPhoto(pendingBiodata.file, pendingBiodata.file.name);
            }
            setPendingBiodata(null);
            onToast('Biodata updated successfully.');
          } catch (err) {
            onToast(err instanceof Error ? err.message : 'Failed to save biodata');
          } finally {
            setBusy(false);
          }
        }}
      />

      <ConfirmModal
        open={deleteIndex !== null}
        title="Delete Photo?"
        message="Are you sure you want to delete this photo?"
        confirmLabel="Delete"
        danger
        busy={busy}
        onCancel={() => setDeleteIndex(null)}
        onConfirm={async () => {
          if (deleteIndex === null) return;
          setBusy(true);
          try {
            await deletePhoto(deleteIndex);
            setDeleteIndex(null);
            onToast('Photo deleted.');
          } catch (err) {
            onToast(err instanceof Error ? err.message : 'Delete failed');
          } finally {
            setBusy(false);
          }
        }}
      />
    </div>
  );
};
