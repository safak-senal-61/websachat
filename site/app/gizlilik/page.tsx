import type { Metadata } from 'next';
import LegalPage from '../../components/LegalPage';

export const metadata: Metadata = {
  title: 'Gizlilik Politikası · Websachat',
  description: 'Websachat gizlilik politikası: hangi verileri topladığımız ve nasıl kullandığımız.',
};

const sections = [
  {
    title: '1. Topladığımız bilgiler',
    body: (
      <>
        <p>
          Websachat hesabını oluştururken ve kullanırken şu bilgileri toplarız:
          adın, e-posta adresin, profil fotoğrafın, kullanıcı adın (handle), mesajların,
          sesli mesajların ve paylaştığın fotoğraflar. Ayrıca oda katılımların,
          arkadaşlık ve engelleme listelerin ve güvenlik ayarların da saklanır.
        </p>
        <p>
          Uygulama çökmesi veya hata raporu gibi teknik veriler, hizmeti
          iyileştirmek için toplanabilir. Bu veriler kimliğine bağlı değildir.
        </p>
      </>
    ),
  },
  {
    title: '2. Bilgileri nasıl kullanıyoruz',
    body: (
      <>
        <p>
          Toplanan bilgiler yalnızca Websachat hizmetini sunmak, hesabını yönetmek,
          mesajlaşmayı iletmek, sesli ve görüntülü görüşmeleri başlatmak ve güvenliği
          sağlamak için kullanılır. Bilgilerini reklam amacıyla satmıyoruz.
        </p>
        <p>
          Hesap ayarlarında izin verirsen, yeni mesaj ve çağrı bildirimleri gönderilir.
          Bildirimleri istediğin zaman kapatabilirsin.
        </p>
      </>
    ),
  },
  {
    title: '3. Saklama ve güvenlik',
    body: (
      <>
        <p>
          Verilerin güvenli sunucularda saklanır ve aktarım sırasında şifrelenir.
          Erişim, yalnızca hizmeti sürdürmek için gerekli kişilerle sınırlıdır.
        </p>
        <p>
          Hesabını silmek istersen, destek adresine yaz. Hesabın ve ilişkili verilerin
          makul bir süre içinde kaldırılır.
        </p>
      </>
    ),
  },
  {
    title: '4. Üçüncü taraflar',
    body: (
      <p>
        Websachat; kimlik doğrulama, veri saklama ve medya depolama için güvenilir
        hizmet sağlayıcılar kullanır. Bu sağlayıcılar verilerini yalnızca hizmeti
        sunmak için işler ve kendi amaçları için kullanmaz.
      </p>
    ),
  },
  {
    title: '5. Hakların',
    body: (
      <p>
        Verilerine erişme, düzeltme veya silme talebinde bulunabilirsin. Ayrıca
        veri işlemeye itiraz etme hakkın da vardır. Bu talepler için bize e-posta
        ile ulaş.
      </p>
    ),
  },
  {
    title: '6. İletişim',
    body: (
      <p>
        Gizlilik politikasıyla ilgili soruların için destek@websachat.com adresine yaz.
      </p>
    ),
  },
];

export default function GizlilikPage() {
  return (
    <LegalPage
      title="Gizlilik Politikası"
      subtitle="Websachat olarak verilerini nasıl topladığımızı, kullandığımızı ve koruduğumuzu açıklıyoruz."
      updated="20 Aralık 2026"
      sections={sections}
    />
  );
}