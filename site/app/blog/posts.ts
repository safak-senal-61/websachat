export type Block =
  | { type: "p"; text: string; lead?: boolean }
  | { type: "h2"; text: string }
  | { type: "ul"; items: string[] }
  | { type: "quote"; text: string };

export type Post = {
  slug: string;
  title: string;
  description: string;
  date: string;
  updated?: string;
  readMins: number;
  tag: string;
  blocks: Block[];
};

export const POSTS: Post[] = [
  {
    slug: "sesli-sohbet-uygulamasi-secerken",
    title: "Sesli sohbet uygulaması seçerken nelere bakmalı?",
    description:
      "Sesli sohbet uygulaması seçerken ses kalitesi, moderasyon, gizlilik ve pil tüketimi gibi ölçütleri nasıl değerlendireceğini anlatıyoruz.",
    date: "2026-12-18",
    readMins: 6,
    tag: "Rehber",
    blocks: [
      {
        type: "p",
        lead: true,
        text: "Sesli sohbet uygulamaları ilk bakışta birbirine benzer: oda açarsın, insanlar konuşur, sen dinlersin. Ama günlük kullanımda fark yaratan şeyler genelde ilk ekranda görünmez. Aşağıdaki ölçütler, seçim yaparken işine yarayacak.",
      },
      { type: "h2", text: "1. Ses kalitesi ve gecikme" },
      {
        type: "p",
        text: "Ses kalitesini anlamanın en hızlı yolu, kalabalık bir odada konuşulanları takip edebilmektir. İyi bir uygulama, arka plan gürültüsünü bastırır ve konuşma sırası değiştiğinde gecikme yaratmaz. Test ederken tek kişilik odada değil, en az beş kişinin konuştuğu bir odada dinle.",
      },
      { type: "h2", text: "2. Moderasyon gerçekten çalışıyor mu?" },
      {
        type: "p",
        text: "Her platformda raporlama düğmesi vardır; önemli olan bildirimin karşılık bulması. Bildirilen içeriğin ne kadar sürede incelendiği, karar veren kişinin yetkisi ve kararın kayıt altına alınması belirleyici. Moderasyon kaydı tutmayan bir platformda hesap güvenliği şansa bağlıdır.",
      },
      { type: "h2", text: "3. Gizlilik politikası okunur mu?" },
      {
        type: "p",
        text: "Politika uzunluğu değil, netliği önemli. Hangi verinin toplandığı, ne kadar saklandığı ve kimlerle paylaşıldığı açıkça yazılmalı. “İş ortaklarımızla paylaşabiliriz” gibi geniş ifadeler yerine alt işleyen kategorilerini listeleyen metinler daha güvenilir.",
      },
      {
        type: "ul",
        items: [
          "Veri sorumlusu ve iletişim adresi açık mı?",
          "Saklama süreleri sayıyla belirtilmiş mi?",
          "Silme talebi için süre taahhüdü var mı?",
          "Yurt dışına aktarım varsa hangi güvencelerle yapıldığı yazıyor mu?",
        ],
      },
      { type: "h2", text: "4. Pil ve veri tüketimi" },
      {
        type: "p",
        text: "Saatlerce açık kalan bir sesli oda, kötü optimize edilmiş bir uygulamada pili hızla tüketir. Bir saatlik dinlemede yüzde 10'un üzerinde pil kaybı görüyorsan uygulama arka planda gereğinden fazla iş yapıyor olabilir. Aynı şekilde mobil veride saatte 100 MB üzeri tüketim, ses sıkıştırmasının verimsiz olduğuna işarettir.",
      },
      { type: "h2", text: "5. Topluluk kültürü" },
      {
        type: "p",
        text: "Sesli odaların kalitesi, kullanıcı kitlesinin davranışıyla belirlenir. Odaya girdiğinde ilk iki dakikada ne olduğuna bak: selamlama var mı, yeni gelen biri fark ediliyor mu, konuşma tek kişinin monologu mu? Kültür, moderasyon araçlarından çok topluluğun kendi alışkanlıklarıyla oluşur.",
      },
      {
        type: "quote",
        text: "İyi sesli oda, kalabalık olan değil; yeni gelenin kendini dahil hissettiği odadır.",
      },
      { type: "h2", text: "6. Cihazlar arası tutarlılık" },
      {
        type: "p",
        text: "Aynı hesabı telefonda ve masaüstünde kullanacaksan, okunmamış mesajlar, oda geçmişi ve bildirimler tutarlı olmalı. Bir cihazda kapattığın bildirim diğerinde çalmaya devam ediyorsa senkronizasyon sorunlu demektir.",
      },
      {
        type: "p",
        text: "Websachat’te bu ölçütlerin tamamı tasarım kararı olarak ele alındı: sesli odalarda net konuşma sırası, raporların önceliklendirildiği bir moderasyon kuyruğu, saklama süreleri sayıyla yazılmış bir gizlilik politikası ve tek hesapla tüm cihazlarda aynı deneyim.",
      },
    ],
  },
  {
    slug: "yeni-insanlarla-guvenli-tanisma",
    title: "Yeni insanlarla tanışmanın güvenli yolu",
    description:
      "Sosyal uygulamalarda yeni insanlarla tanışırken sınır koymak, bilgi paylaşımını yönetmek ve rahatsız edici davranışları bildirmek için pratik bir rehber.",
    date: "2026-12-15",
    readMins: 7,
    tag: "Güvenlik",
    blocks: [
      {
        type: "p",
        lead: true,
        text: "Yeni insanlarla tanışmak, sosyal uygulamaların en keyifli tarafı. Aynı zamanda en çok dikkat isteyen tarafı. Bu rehber, tanışmayı korkutucu hale getirmeden sınırlarını korumanın pratik yollarını anlatıyor.",
      },
      { type: "h2", text: "İlk mesajda ne paylaşmalı?" },
      {
        type: "p",
        text: "İlk sohbette kimlik bilgisi vermek zorunda değilsin. Şehir, iş yeri, okul veya adres gibi bilgiler, karşındaki kişiyi tanıdıktan sonra konuşulacak konular. İlgi alanları üzerinden başlayan sohbetler hem daha akıcı hem daha güvenli ilerler.",
      },
      {
        type: "ul",
        items: [
          "Ad ve soyad yerine kullanıcı adıyla başla.",
          "Fotoğrafında kimliğini açık eden detaylar bulunmasın.",
          "IBAN, kimlik numarası veya doğum tarihi gibi verileri paylaşma.",
          "Uygulama dışına taşınmayı acele etme; ilk gün başka bir platforma geçmek için neden yok.",
        ],
      },
      { type: "h2", text: "Sınır koymak kabalık değil" },
      {
        type: "p",
        text: "Bir sohbetin yönünden rahatsızsan bunu söylemek zorunda değilsin; sessize alabilir veya engelleyebilirsin. Engelleme, karşı tarafa gerekçe sunman gereken bir işlem değil. Sosyal platformlarda sınır koymak, ilişkiyi bitirmek değil; kendi alanını korumak anlamına gelir.",
      },
      { type: "h2", text: "Rahatsız edici davranışı bildirmek" },
      {
        type: "p",
        text: "Bildirim yaparken mesajın ekran görüntüsünü almak zorunda değilsin; uygulama içi bildirim, içeriği bağlamıyla birlikte moderasyona iletir. Ne olduğunu kısa ve somut yazmak incelemeyi hızlandırır: “Aynı mesajı üç kez gönderdi”, “Görüntülü aramada ekran görüntüsü almaya çalıştı” gibi.",
      },
      {
        type: "quote",
        text: "Bir davranışın rahatsız edici olup olmadığına karar vermek için gerekçe üretmek zorunda değilsin. Rahatsız hissetmek yeterli bir sebeptir.",
      },
      { type: "h2", text: "Görüntülü sohbette dikkat" },
      {
        type: "p",
        text: "Görüntülü görüşmede kamera açmak zorunlu değil. İlk görüşmede kamera kapalı başlamak, karşındaki kişiyi tanımadan görüntü paylaşmamak makul bir tercih. Görüşme sırasında ekran görüntüsü veya kayıt alınmasına izin verme; bu tür bir talep ciddi bir uyarı işaretidir.",
      },
      { type: "h2", text: "Karşı tarafın sınırlarına saygı" },
      {
        type: "p",
        text: "Güvenlik tek yönlü değil. Cevap gelmiyorsa ısrar etmemek, “hayır” cevabını tartışmaya açmamak ve görüntü paylaşımı için baskı kurmamak gerekir. Bir kullanıcı seni engellediyse yeni hesap açıp ulaşmaya çalışmak, platformun en ciddi ihlallerinden biri.",
      },
      { type: "h2", text: "Ne zaman destek ekibine yazmalı?" },
      {
        type: "p",
        text: "Şantaj, tehdit, reşit olmayan biriyle iletişim girişimi veya finansal dolandırıcılık şüphesi varsa uygulama içi bildirime ek olarak support@websachat.com adresine yaz. Bu tür vakalar öncelikli kuyruğa alınır ve inceleme kayıt altına alınır.",
      },
    ],
  },
  {
    slug: "parti-oyunlari-sohbeti-canlandiriyor",
    title: "Parti oyunları sohbeti neden canlandırıyor?",
    description:
      "Sesli odalarda parti oyunlarının sohbeti nasıl hızlandırdığını, hangi oyunun hangi kalabalığa uyduğunu ve iyi bir oyun oturumunun nasıl kurulduğunu anlatıyoruz.",
    date: "2026-12-11",
    readMins: 5,
    tag: "Topluluk",
    blocks: [
      {
        type: "p",
        lead: true,
        text: "Kalabalık bir sesli odada ilk dakikalar genelde sessiz geçer. Herkes konuşmak ister ama kimse başlamaz. Parti oyunları tam bu noktada devreye giriyor: konuşmayı bir göreve bağlıyor ve sırayı doğal olarak dağıtıyor.",
      },
      { type: "h2", text: "Oyun, konuşma için bir çerçeve kurar" },
      {
        type: "p",
        text: "Serbest sohbette söz almak cesaret ister. Oyun modunda ise sıra bellidir: sıradaki kişi konuşur, diğerleri dinler. Bu yapı, çekingen katılımcıların da sohbete girmesini kolaylaştırır. Birkaç tur sonra oyun bırakılsa bile oda artık konuşmaya başlamış olur.",
      },
      { type: "h2", text: "Hangi oyun kime uygun?" },
      {
        type: "ul",
        items: [
          "Kim Casus? — Birbirini tanımayan kalabalıklar için ideal; konuşma ve ipucu verme üzerine kurulu.",
          "Doğruluk mu Cesaret mi — Daha samimi, tanışıklığı olan gruplarda eğlenceli; soruların sınırları oda sahibinde.",
          "Hızlı Bilgi Yarışması — Rekabetten hoşlanan, hızlı tempoyu seven gruplar için.",
        ],
      },
      { type: "h2", text: "İyi bir oyun oturumu nasıl kurulur?" },
      {
        type: "p",
        text: "Oda sahibinin ilk işi kuralları kısa tutmak: kaç tur oynanacağı, süre sınırı ve herkesin katılıp katılmayacağı baştan söylenmeli. Oyun sırasında moderasyon tarafında en çok işe yarayan kural ise kişisel saldırıların oyunun parçası sayılmaması. Rekabet eğlenceli, aşağılama değil.",
      },
      {
        type: "quote",
        text: "Oyunun amacı kazanmak değil, herkesin konuşacak bir cümle bulması.",
      },
      { type: "h2", text: "Oyun bittikten sonrası" },
      {
        type: "p",
        text: "Oturum bittiğinde odayı kapatmak yerine birkaç dakika serbest sohbete bırakmak, tanışıklığın kalıcı olmasını sağlıyor. Oyun bir buz kırıcı; asıl bağ sonrasındaki sohbette kuruluyor. Websachat’te parti oyunları bu yüzden odanın içinde çalışır, ayrı bir ekrana geçmez.",
      },
    ],
  },
  {
    slug: "goruntulu-sohbette-gizlilik-ayarlari",
    title: "Görüntülü sohbette gizlilik: 7 pratik ayar",
    description:
      "Görüntülü sohbet kullanırken kamerayı, bildirimleri ve görünürlüğü nasıl yöneteceğine dair yedi pratik gizlilik ayarı.",
    date: "2026-12-06",
    readMins: 6,
    tag: "Gizlilik",
    blocks: [
      {
        type: "p",
        lead: true,
        text: "Görüntülü sohbetin gizliliği, yalnızca platformun şifrelemesine bağlı değil. Cihazındaki ayarlar ve görüşme sırasındaki alışkanlıklar, kimin neyi gördüğünü doğrudan belirliyor. İşte en çok fark yaratan yedi ayar.",
      },
      { type: "h2", text: "1. Kamera iznini uygulama bazında yönet" },
      {
        type: "p",
        text: "Kamera iznini yalnızca görüşme sırasında vermek, kalıcı izin vermekten daha güvenli. Android’de Ayarlar > Uygulamalar > Websachat > İzinler yolundan izni görüşme dışında kapatabilirsin.",
      },
      { type: "h2", text: "2. Arka planı kontrol et" },
      {
        type: "p",
        text: "Kamera açıldığında görünen alan, tahmin ettiğinden fazlasını gösterebilir: belgeler, ekranlar, adres bilgisi. Görüşme öncesi kamerayı bir saniye açıp çerçeveyi kontrol etmek iyi bir alışkanlık.",
      },
      { type: "h2", text: "3. Bildirimleri sessiz saate al" },
      {
        type: "p",
        text: "Görüşme sırasında gelen bildirimler, karşı tarafa kiminle konuştuğun veya hangi uygulamaları kullandığın hakkında bilgi sızdırabilir. Sessiz saatler veya rahatsız etme modu bunu engeller.",
      },
      { type: "h2", text: "4. Ekran paylaşımını bilinçli kullan" },
      {
        type: "p",
        text: "Ekran paylaşırken tüm bildirimler ve açık sekmeler görünür. Paylaşımdan önce diğer sekmeleri kapatmak ve bildirimleri duraklatmak, istemeden paylaşılan bilgi riskini azaltır.",
      },
      { type: "h2", text: "5. Kayıt taleplerine hayır de" },
      {
        type: "p",
        text: "Görüntülü görüşmenin kaydedilmesi, rızan olmadan yapıldığında ciddi bir gizlilik ihlali. Karşı taraf kayıt almak istiyorsa bunu açıkça söylemek zorunda; kabul etmek zorunda değilsin.",
      },
      { type: "h2", text: "6. Görünürlüğü daralt" },
      {
        type: "p",
        text: "Profilini kimlerin görebileceğini ve görüntülü eşleşmede hangi bilgilerin görüneceğini ayarlardan sınırlayabilirsin. Tanımadığın kişilerin geçmiş gönderilerini görmesini istemiyorsan profil görünürlüğünü daraltmak yeterli.",
      },
      { type: "h2", text: "7. Oturumları düzenli kontrol et" },
      {
        type: "p",
        text: "Aktif oturumlar listesinde tanımadığın bir cihaz varsa hemen kapat ve şifreni değiştir. İki adımlı doğrulamayı açmak, hesap ele geçirilmesine karşı en etkili tek önlem.",
      },
      {
        type: "quote",
        text: "Gizlilik bir ayar değil, alışkanlık. Küçük kontroller toplamda büyük fark yaratıyor.",
      },
      {
        type: "p",
        text: "Websachat’te kamera ve mikrofon izinleri yalnızca senin onayınla açılır, görüşme sırasında istediğin an kapatılabilir. Veri işleme detayları Gizlilik Politikası’nda, saklama süreleriyle birlikte yer alıyor.",
      },
    ],
  },
];

export function getPost(slug: string) {
  return POSTS.find((p) => p.slug === slug) ?? null;
}
