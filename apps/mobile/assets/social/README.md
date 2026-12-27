# Websachat görselleri

Uygulama `parts/` altındaki 164 ayrı RGBA PNG dosyasını kullanır. `parts.json` her parçanın kaynak panosunu, kesim dikdörtgenini ve kaynak ve çıktı piksel boyutlarını içerir. `art2.png`, `art3.png`, `art4.png` tasarım kaynaklarıdır, çalışma anında pano kırpılması yapılmaz.

`avatar_default.png` yüksek çözünürlükte yeniden üretilen şeffaf varsayılan avatardır. Kullanıcının yüklediği fotoğraf varsa önceliklidir. Panodan ayrılan diğer resimlere 3 kat Lanczos örnekleme ve hafif keskinlik uygulanır. Bu işlem gerçek yüksek çözünürlüklü bir kaynaktaki ayrıntıyı sağlamaz. Kesme ve şeffaflaştırma kayıp ayrıntıyı yeniden üretmez. Bazı parçalar metin içeren kart bileşenleridir ve otomatik ayrımın el ile görsel kontrolü gerekebilir.

Parçaları tekrar üretmek için mobil proje klasöründen `python tool/split_boards.py` çalıştırın. Python ortamında Pillow, NumPy ve SciPy gerekir. Betik koyu dış zeminle bağlantılı pikselleri şeffaflaştırır, figürün içindeki koyu renkleri korur.
