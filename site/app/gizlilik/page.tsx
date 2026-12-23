import LegalPage from '../../components/LegalPage';
import { pageMeta } from '../../lib/seo';

export const metadata = pageMeta({
  title: 'Gizlilik Politikası · Websachat',
  description:
    'Websachat gizlilik politikası: hangi verileri topluyoruz, neden işliyoruz, kimlerle paylaşıyoruz ve haklarınızı nasıl kullanırsınız.',
  path: '/gizlilik/',
  trPath: '/gizlilik/',
  enPath: '/en/privacy/',
});

const sections = [
  {
    title: '1. Kapsam ve veri sorumlusu',
    body: (
      <>
        <p>
          Bu gizlilik politikası websachat.com web sitesi, Websachat Android
          uygulaması ve bu hizmetlere bağlı sunucu uçları için geçerlidir.
          Politikada &quot;biz&quot; ve &quot;Websachat&quot; ifadeleri aynı hizmeti
          işleten ekibi anlatır.
        </p>
        <p>
          Veri sorumlusu Websachat&apos;tır. Kişisel verilerin işlenmesiyle ilgili
          sorularını, erişim ve silme taleplerini support@websachat.com adresine
          iletebilirsin. Talepleri kimliğini doğruladıktan sonra en geç 30 gün
          içinde yanıtlarız.
        </p>
      </>
    ),
  },
  {
    title: '2. Topladığımız veriler',
    body: (
      <>
        <p>Hizmeti sunabilmek için şu veri gruplarını toplarız:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>
            <b>Hesap bilgileri:</b> e-posta adresi, kullanıcı adı, şifrenin geri
            döndürülemez özeti, e-posta doğrulama durumu ve hesap oluşturma
            tarihi.
          </li>
          <li>
            <b>Profil bilgileri:</b> görünen ad, profil fotoğrafı, kısa biyografi,
            ilgi alanları ve profil görünürlük ayarların.
          </li>
          <li>
            <b>İçerik:</b> gönderdiğin mesajlar, sesli mesajlar, fotoğraflar,
            gönderiler, oda katılımların, beğeni ve yorumların ile parti
            oyunlarındaki sonuçların.
          </li>
          <li>
            <b>Teknik veriler:</b> IP adresi, cihaz modeli, işletim sistemi ve
            uygulama sürümü, oturum açma kayıtları, çökme ve hata raporları.
          </li>
          <li>
            <b>Kullanım verileri:</b> hangi ekranları açtığın, arama sorguların,
            bildirimlere verdiğin tepkiler ve oturum süresi.
          </li>
          <li>
            <b>Sesli ve görüntülü görüşme verileri:</b> arama süresi, katılımcı
            sayısı ve bağlantı kalitesi gibi teknik ölçümler. Oda ve aramalar
            varsayılan olarak kaydedilmez; kayıt yalnızca tüm katılımcıların açık
            bilgisiyle ve arayüzde gösterilen bir uyarıyla başlatılabilir.
          </li>
        </ul>
        <p>
          Ödeme özellikleri sunulduğunda kart bilgilerin doğrudan bizde
          saklanmaz; ödeme kuruluşunun döndürdüğü işlem kimliği ve makbuz
          bilgisi tutulur.
        </p>
      </>
    ),
  },
  {
    title: '3. Verileri hangi amaçla işliyoruz',
    body: (
      <>
        <p>Topladığımız verileri şu amaçlarla kullanırız:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Hesabını oluşturmak, oturumunu doğrulamak ve hizmeti sunmak.</li>
          <li>Mesajları, odaları ve görüşmeleri iletmek; katılımcıları eşleştirmek.</li>
          <li>İlgi alanlarına göre oda, yayın ve kişi önerileri hazırlamak.</li>
          <li>Bildirim göndermek; bildirim tercihlerini uygulamak.</li>
          <li>Spam, dolandırıcılık, taciz ve kural ihlallerini tespit edip önlemek.</li>
          <li>Hata ayıklamak, performansı ölçmek ve hizmeti geliştirmek.</li>
          <li>Destek taleplerini yanıtlamak ve yasal yükümlülükleri yerine getirmek.</li>
        </ul>
        <p>
          Verilerini reklam amacıyla satmayız ve üçüncü taraflara pazarlama
          amacıyla devretmeyiz.
        </p>
      </>
    ),
  },
  {
    title: '4. İşlemenin hukuki dayanağı',
    body: (
      <>
        <p>
          Kişisel verilerini 6698 sayılı Kişisel Verilerin Korunması Kanunu&apos;nun
          5. maddesindeki şu dayanaklara göre işleriz: sözleşmenin kurulması ve
          ifası, hukuki yükümlülüğün yerine getirilmesi, bir hakkın tesisi veya
          korunması ve meşru menfaat.
        </p>
        <p>
          Pazarlama bildirimleri, isteğe bağlı profil alanları ve analitik
          çerezler gibi rızaya dayanan işlemler için ayrıca açık rızanı isteriz.
          Rızanı dilediğin zaman geri çekebilirsin; geri çekme, o ana kadar
          yapılan işlemleri etkilemez.
        </p>
      </>
    ),
  },
  {
    title: '5. Çerezler ve benzeri teknolojiler',
    body: (
      <>
        <p>
          Web sitesinde oturumun sürekliliği ve güvenlik için zorunlu çerezler
          kullanılır. Bu çerezler olmadan giriş ve doğrulama akışları çalışmaz.
        </p>
        <p>
          Ziyaret sayısı ve sayfa performansı gibi ölçümler için analitik
          çerezler yalnızca onay verdiğinde çalışır. Tarayıcı ayarlarından
          çerezleri silebilir veya engelleyebilirsin; bu durumda bazı özellikler
          beklendiği gibi çalışmayabilir.
        </p>
      </>
    ),
  },
  {
    title: '6. Verileri kimlerle paylaşıyoruz',
    body: (
      <>
        <p>
          Hizmeti çalıştırmak için sınırlı sayıda hizmet sağlayıcıyla çalışırız.
          Sağlayıcılar verileri yalnızca bizim talimatımızla ve hizmetin gerektirdiği
          ölçüde işler:
        </p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Supabase: kimlik doğrulama ve oturum yönetimi.</li>
          <li>Neon: uygulama veritabanı.</li>
          <li>Cloudflare R2 ve Workers: medya depolama ve API barındırma.</li>
          <li>Agora ve RealtimeKit: sesli ve görüntülü görüşme altyapısı.</li>
          <li>
            OneSignal: push bildirimleri ve işlemsel e-posta gönderimi (e-posta
            adresi doğrulama ve şifre sıfırlama mesajları).
          </li>
        </ul>
        <p>
          Bunların dışında verilerini yalnızca geçerli bir yasal talep karşısında
          yetkili kurumlarla, birleşme veya devir durumunda ise alıcıyla ve
          bildirim yaparak paylaşabiliriz. Her durumda paylaşım, ilgili mevzuatın
          öngördüğü sınırlarla bağlıdır.
        </p>
        <p>
          OneSignal&apos;i push bildirimleri ve işlemsel e-posta gönderimi için
          kullanırız. İşlemsel e-postalar hesabını oluşturmak ve güvenliğini
          sağlamak için gereklidir; şu anda e-posta adresi doğrulama ve şifre
          sıfırlama mesajlarını kapsar. Pazarlama veya tanıtım e-postası
          göndermiyoruz ve hesap oluşturmak pazarlama izni sayılmaz.
        </p>
      </>
    ),
  },
  {
    title: '7. Yurt dışına aktarım',
    body: (
      <p>
        Kullandığımız altyapı sağlayıcılarının sunucuları Türkiye dışında
        bulunabilir. Bu nedenle verilerin yurt dışına aktarılması gerekebilir.
        Aktarım, Kişisel Verilerin Korunması Kanunu&apos;nun 9. maddesi
        kapsamında uygun güvencelerle, standart sözleşmeler ve sağlayıcıların
        veri işleme taahhütleri üzerinden yapılır.
      </p>
    ),
  },
  {
    title: '8. Verilerin saklanma süresi',
    body: (
      <>
        <p>
          Hesap ve profil verilerin, hesabın açık olduğu sürece saklanır. Hesabını
          sildiğinde verilerin erişilebilir sistemlerden 30 gün içinde kaldırılır
          ve yedeklerden en geç 90 gün içinde silinir.
        </p>
        <p>
          Güvenlik kayıtları ve işlem geçmişi gibi yasal olarak saklanması gereken
          veriler, ilgili mevzuatta öngörülen süre boyunca tutulur. Kişiyle
          ilişkilendirilemeyen toplu istatistikler daha uzun süre saklanabilir.
        </p>
      </>
    ),
  },
  {
    title: '9. Veri güvenliği',
    body: (
      <>
        <p>
          Veriler aktarım sırasında TLS ile şifrelenir, şifreler geri
          döndürülemez biçimde saklanır ve veritabanı erişimi satır düzeyi
          güvenlik kurallarıyla sınırlandırılır. Yönetim paneli ve sunucu
          anahtarlarına erişim yalnızca yetkili kişilerle ve kayıt altına alınan
          işlemlerle mümkündür.
        </p>
        <p>
          Bir veri ihlali tespit edersek, etkilenen kullanıcıları ve yetkili
          makamları mevzuatın öngördüğü süre içinde bilgilendiririz.
        </p>
      </>
    ),
  },
  {
    title: '10. Haklarınız',
    body: (
      <>
        <p>Kişisel verilerinizle ilgili olarak şu haklara sahipsin:</p>
        <ul className="ml-5 list-disc space-y-1">
          <li>Verilerinin işlenip işlenmediğini öğrenme ve işlenmişse buna ilişkin bilgi talep etme.</li>
          <li>İşleme amacını ve amaca uygun kullanılıp kullanılmadığını öğrenme.</li>
          <li>Eksik veya yanlış verilerin düzeltilmesini isteme.</li>
          <li>Verilerinin silinmesini veya yok edilmesini isteme.</li>
          <li>Aktarıldığı üçüncü kişileri öğrenme.</li>
          <li>Otomatik sistemlerle analiz sonucu aleyhine bir sonuca itiraz etme.</li>
          <li>Kanuna aykırı işleme nedeniyle zarara uğrarsan tazminat talep etme.</li>
        </ul>
        <p>
          Talebini support@websachat.com adresine, hesabında kayıtlı e-posta
          adresinden gönder. Sonuçtan memnun kalmazsan Kişisel Verileri Koruma
          Kurulu&apos;na şikâyette bulunabilirsin.
        </p>
      </>
    ),
  },
  {
    title: '11. Çocukların gizliliği',
    body: (
      <p>
        Websachat 13 yaşından küçük çocuklara yönelik değildir ve bu yaş
        grubundan bilerek veri toplamayız. 13-18 yaş arasındaki kullanıcılar
        hizmeti ebeveyn veya vasi onayıyla kullanmalıdır. Bir çocuğa ait verinin
        izinsiz toplandığını fark edersek hesabı kapatır ve verileri sileriz.
        Ebeveynler bu konuda support@websachat.com adresine başvurabilir.
      </p>
    ),
  },
  {
    title: '12. Politikadaki değişiklikler',
    body: (
      <p>
        Bu politikayı hizmetteki değişikliklere veya mevzuata göre
        güncelleyebiliriz. Güncel sürüm her zaman bu sayfada yayınlanır ve son
        güncelleme tarihi sayfanın başında belirtilir. Haklarını önemli ölçüde
        etkileyen bir değişiklik olduğunda uygulama içinde veya e-posta ile ayrıca
        bilgilendirme yaparız.
      </p>
    ),
  },
  {
    title: '13. İletişim',
    body: (
      <p>
        Gizlilik politikası, kişisel veriler ve silme talepleri için
        support@websachat.com adresine yazabilirsin. Talepleri kimliğini
        doğruladıktan sonra en geç 30 gün içinde yanıtlarız.
      </p>
    ),
  },
];

export default function GizlilikPage() {
  return (
    <LegalPage
      title="Gizlilik Politikası"
      subtitle="Websachat olarak verilerini nasıl topladığımızı, kullandığımızı ve koruduğumuzu açıklıyoruz."
      updated="23 Aralık 2026"
      sections={sections}
      alternateHref="/en/privacy/"
      alternateLabel="English"
    />
  );
}
