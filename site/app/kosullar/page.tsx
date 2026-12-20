import type { Metadata } from 'next';
import LegalPage from '../../components/LegalPage';

export const metadata: Metadata = {
  title: 'Kullanım Şartları · Websachat',
  description: 'Websachat kullanım şartları ve kuralları.',
};

const sections = [
  {
    title: '1. Kabul',
    body: (
      <p>
        Websachat uygulamasını veya web sitesini kullanarak bu kullanım şartlarını
        kabul etmiş olursun. Kabul etmiyorsan, hizmeti kullanma.
      </p>
    ),
  },
  {
    title: '2. Hesap',
    body: (
      <>
        <p>
          Hesabını oluştururken doğru ve güncel bilgi ver. Hesabının güvenliğinden
          sen sorumlusun. Şifreni kimseyle paylaşma.
        </p>
        <p>
          13 yaşından küçükler Websachat kullanamaz. 13-18 yaş arası kullanıcılar
          ebeveyn veya vasi onayıyla kullanmalıdır.
        </p>
      </>
    ),
  },
  {
    title: '3. Kabul edilebilir kullanım',
    body: (
      <>
        <p>Websachat'ı kullanırken şunları yapmamalısın:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Başkalarını rahatsız etmek, tehdit etmek veya taciz etmek.</li>
          <li>Nefret söylemi, ayrımcılık veya şiddet içeren içerik paylaşmak.</li>
          <li>Başkalarının kişisel bilgilerini izinsiz paylaşmak.</li>
          <li>Spam, sahte hesap veya otomatik bot kullanımı.</li>
          <li>Uygulamayı kırma, tersine mühendislik veya yetkisiz erişim denemesi.</li>
        </ul>
      </>
    ),
  },
  {
    title: '4. İçerik',
    body: (
      <p>
        Paylaştığın içeriklerin sorumluluğu sana aittir. Websachat, kuralları
        ihlal eden içerikleri kaldırma ve ilgili hesapları askıya alma veya
        kapatma hakkını saklı tutar.
      </p>
    ),
  },
  {
    title: '5. Güvenlik ve şikayet',
    body: (
      <p>
        Rahatsız edici kullanıcıları engelleyebilir ve gönderi, kullanıcı, oda veya
        canlı yayını şikayet edebilirsin. Şikayetler incelenir ve gerekli işlem
        yapılır. Acil güvenlik durumlarında yerel yetkililere başvur.
      </p>
    ),
  },
  {
    title: '6. Hizmet değişiklikleri',
    body: (
      <p>
        Websachat hizmetini önceden haber vermeden değiştirme, askıya alma veya
        sonlandırma hakkını saklı tutar. Hizmet kesintilerinden sorumlu tutulamayız.
      </p>
    ),
  },
  {
    title: '7. Sorumluluk sınırlaması',
    body: (
      <p>
        Websachat "olduğu gibi" sunulur. Dolaylı, özel veya sonuç olarak ortaya
        çıkan zararlardan sorumlu tutulamayız. Hizmet kullanımından doğan
        sorumluluk, yasal olarak izin verilen ölçüyle sınırlıdır.
      </p>
    ),
  },
  {
    title: '8. İletişim',
    body: (
      <p>
        Kullanım şartlarıyla ilgili soruların için destek@websachat.com adresine yaz.
      </p>
    ),
  },
];

export default function KosullarPage() {
  return (
    <LegalPage
      title="Kullanım Şartları"
      subtitle="Websachat'ı kullanırken uyman gereken kurallar ve koşullar."
      updated="20 Aralık 2026"
      sections={sections}
    />
  );
}