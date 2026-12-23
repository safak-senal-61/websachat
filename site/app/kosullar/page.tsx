import LegalPage from '../../components/LegalPage';
import { pageMeta } from '../../lib/seo';

export const metadata = pageMeta({
  title: 'Kullanım Şartları · Websachat',
  description:
    'Websachat kullanım şartları: hesap kuralları, kabul edilebilir kullanım, içerik hakları ve hizmet koşulları.',
  path: '/kosullar/',
  trPath: '/kosullar/',
  enPath: '/en/terms/',
});

const sections = [
  {
    title: '1. Kabul ve kapsam',
    body: (
      <>
        <p>
          Websachat web sitesini veya Android uygulamasını kullanarak bu kullanım
          şartlarını kabul etmiş olursun. Şartları kabul etmiyorsan hizmeti
          kullanma.
        </p>
        <p>
          Bu şartlar; hesap oluşturma, mesajlaşma, sesli odalar, görüntülü sohbet,
          canlı yayın ve parti oyunları dahil hizmetin tüm bölümleri için
          geçerlidir. Gizlilik Politikası bu şartların ayrılmaz parçasıdır.
        </p>
      </>
    ),
  },
  {
    title: '2. Hesap oluşturma ve güvenlik',
    body: (
      <>
        <p>
          Hesabını oluştururken doğru ve güncel bilgi ver. Hesabının ve şifrenin
          güvenliğinden sen sorumlusun; şifreni kimseyle paylaşma ve şüpheli bir
          giriş fark ettiğinde şifreni değiştir.
        </p>
        <p>
          Hesabın altında yapılan işlemlerden, aksi ispatlanana kadar sen
          sorumlusun. Hesabının izinsiz kullanıldığını düşünüyorsan derhal
          support@websachat.com adresine bildir.
        </p>
        <p>
          Kayıt için kullanacağın e-posta adresinin sana ait olduğundan ve güncel
          kaldığından emin ol. Websachat, hesabını oluşturmak ve güvenliğini
          sağlamak için doğrulama ve şifre sıfırlama gibi işlemsel e-postalar
          gönderir. Bu adrese gönderilen mesajlardan hesabın kapsamında sen
          sorumlusun. Başkasının e-posta adresini kullanarak hesap oluşturamaz,
          spam veya yanıltıcı e-posta talepleri gönderemezsin. Beklemediğin bir
          e-posta alırsan support@websachat.com adresine bildir.
        </p>
      </>
    ),
  },
  {
    title: '3. Yaş sınırı',
    body: (
      <p>
        Websachat 13 yaşından küçük çocuklar tarafından kullanılamaz. 13-18 yaş
        arasındaki kullanıcılar hizmeti ebeveyn veya vasi onayıyla kullanmalıdır.
        Yaş sınırını karşılamadığı tespit edilen hesaplar kapatılır.
      </p>
    ),
  },
  {
    title: '4. Kabul edilebilir kullanım',
    body: (
      <>
        <p>Websachat&apos;ı kullanırken şunları yapmamalısın:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Başkalarını rahatsız etmek, tehdit etmek, taciz etmek veya takip etmek.</li>
          <li>Nefret söylemi, ayrımcılık, şiddet veya cinsel istismar içeren içerik paylaşmak.</li>
          <li>Başkalarının kişisel bilgilerini veya özel görüntülerini izinsiz paylaşmak.</li>
          <li>Spam göndermek, sahte hesap açmak veya otomatik bot kullanmak.</li>
          <li>Uygulamayı kırmak, tersine mühendislik yapmak veya yetkisiz erişim denemek.</li>
          <li>Hizmeti yavaşlatacak veya altyapıya zarar verecek şekilde kullanmak.</li>
          <li>Yasa dışı faaliyet yürütmek veya yasa dışı içerik paylaşmak.</li>
        </ul>
      </>
    ),
  },
  {
    title: '5. Kullanıcı içeriği ve lisans',
    body: (
      <>
        <p>
          Paylaştığın gönderi, mesaj, fotoğraf, ses kaydı ve diğer içeriklerin
          sorumluluğu sana aittir. İçeriği paylaşmak için gerekli haklara sahip
          olduğunu kabul edersin.
        </p>
        <p>
          Websachat&apos;a, içeriğini yalnızca hizmeti sunmak ve geliştirmek için
          (barındırma, iletme, yeniden boyutlandırma ve önizleme gibi) kullanma
          izni verirsin. Bu izin dünya çapında, telifsiz ve alt lisans verilebilir
          niteliktedir; içeriği sildiğinde veya hesabını kapattığında makul süre
          içinde sona erer. Yasal saklama yükümlülükleri ve başkalarına
          iletilmiş mesajların kopyaları bu kapsamın dışında kalabilir.
        </p>
      </>
    ),
  },
  {
    title: '6. Sesli odalar, görüntülü sohbet ve canlı yayın',
    body: (
      <>
        <p>
          Sesli odalarda ve görüntülü sohbetlerde diğer katılımcıların
          rızası olmadan kayıt alamazsın. Oda sahibi ve moderatörler, kurallara
          uymayan katılımcıları susturabilir veya odadan çıkarabilir.
        </p>
        <p>
          Canlı yayınlarda müzik, film veya başka telifli içeriği izinsiz
          yayınlamak yasaktır. Yayın sırasında paylaşılan görüntülerin ve
          bilgilerin herkese açık olacağını unutma.
        </p>
      </>
    ),
  },
  {
    title: '7. Parti oyunları',
    body: (
      <p>
        Parti oyunları oda içinde eğlence amacıyla sunulur. Oyun sırasında
        küçük düşürücü, tehdit edici veya ayrımcı davranışlar da bu şartların
        ihlali sayılır. Hile, bot veya oyun akışını bozacak müdahaleler
        yasaktır; bu tür hesaplar oyunlardan geçici olarak men edilebilir.
      </p>
    ),
  },
  {
    title: '8. Ücretli özellikler ve iadeler',
    body: (
      <p>
        İleride ücretli özellik, sanal hediye veya abonelik sunulursa, fiyatlar
        ve koşullar satın alma öncesinde açıkça gösterilir. Dijital içeriklerin
        tesliminden sonra cayma hakkı, tüketici mevzuatının izin verdiği ölçüde
        sınırlanabilir. Hatalı veya çift çekim durumunda support@websachat.com
        adresine başvurduğunda inceleme yapılır ve uygun iade sağlanır.
      </p>
    ),
  },
  {
    title: '9. Fikri mülkiyet',
    body: (
      <p>
        Websachat adı, logosu, arayüzü, yazılımı ve içerikleri Websachat&apos;a
        veya lisans verenlerine aittir. Bu şartlar kapsamında sana yalnızca
        hizmeti kişisel ve devredilemez biçimde kullanma hakkı verilir. İzinsiz
        kopyalama, dağıtma veya ticari kullanım yasaktır.
      </p>
    ),
  },
  {
    title: '10. Hizmetin askıya alınması ve fesih',
    body: (
      <>
        <p>
          Bu şartları veya topluluk kurallarını ihlal eden hesapları uyarabilir,
          geçici olarak kısıtlayabilir veya kalıcı olarak kapatabiliriz. Ciddi
          ihlallerde içerik, bildirim yapılmadan kaldırılabilir.
        </p>
        <p>
          Hesabını istediğin zaman uygulama içinden kapatabilirsin. Kapatma
          sonrasında verilerinin saklanması Gizlilik Politikası&apos;ndaki sürelere
          göre yürütülür.
        </p>
      </>
    ),
  },
  {
    title: '11. Sorumluluk sınırı',
    body: (
      <p>
        Websachat &quot;olduğu gibi&quot; sunulur. Kesintisiz veya hatasız çalışacağına
        dair bir garanti vermeyiz. Kullanıcılar arasındaki iletişimin içeriğinden
        kullanıcılar sorumludur. Yasaların izin verdiği ölçüde, dolaylı veya
        sonuç olarak doğan zararlardan sorumlu tutulamayız. Bu sınırlama,
        tüketici mevzuatından doğan ve sözleşmeyle kaldırılamayacak haklarını
        etkilemez.
      </p>
    ),
  },
  {
    title: '12. Uygulanacak hukuk ve uyuşmazlıklar',
    body: (
      <p>
        Bu şartlar Türkiye Cumhuriyeti hukukuna tabidir. Uyuşmazlıklarda Türkiye
        mahkemeleri ve yetkili tüketici hakem heyetleri görevlidir. Tüketici
        sıfatıyla sahip olduğun zorunlu haklar saklıdır.
      </p>
    ),
  },
  {
    title: '13. Şartlardaki değişiklikler',
    body: (
      <p>
        Bu şartları hizmetteki değişikliklere veya mevzuata göre güncelleyebiliriz.
        Güncel sürüm bu sayfada yayınlanır ve son güncelleme tarihi sayfanın
        başında belirtilir. Önemli değişikliklerde uygulama içinde veya e-posta
        ile bilgilendirme yaparız. Değişiklikten sonra hizmeti kullanmaya devam
        etmen, güncel şartları kabul ettiğin anlamına gelir.
      </p>
    ),
  },
  {
    title: '14. İletişim',
    body: (
      <p>
        Kullanım şartlarıyla ilgili soruların için support@websachat.com adresine
        yaz. Talepleri en geç 30 gün içinde yanıtlarız.
      </p>
    ),
  },
];

export default function KosullarPage() {
  return (
    <LegalPage
      title="Kullanım Şartları"
      subtitle="Websachat'ı kullanırken uyman gereken kurallar ve koşullar."
      updated="23 Aralık 2026"
      sections={sections}
      alternateHref="/en/terms/"
      alternateLabel="English"
    />
  );
}
