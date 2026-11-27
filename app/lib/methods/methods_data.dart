import '../models.dart';

/// Bir metodun öğrenme sayfası içeriği.
/// Yazım kuralı: metin Türkçe; teknik terimler İngilizce, ilk geçtiği yerde (Türkçe karşılık).
class Method {
  final String id;
  final String name;
  final String full;
  final String level; // Temel | Orta | İleri
  final String group;
  final String oneLiner;
  final List<String> intuition;
  final List<String> steps;
  final String? formula;
  final String? formulaNote;
  final List<Term> terms;
  final List<String> related;
  final String? paper;
  final String? paperUrl;
  final List<String> aliases;

  const Method({
    required this.id,
    required this.name,
    required this.full,
    required this.level,
    required this.group,
    required this.oneLiner,
    required this.intuition,
    this.steps = const [],
    this.formula,
    this.formulaNote,
    this.terms = const [],
    this.related = const [],
    this.paper,
    this.paperUrl,
    this.aliases = const [],
  });
}

const methodGroups = [
  'Temeller',
  'Mimariler',
  'Tespit & Segmentasyon',
  'Üretken Modeller',
  '3D & Sahne',
  'Öğrenme Paradigmaları',
  'Verimlilik',
];

const levelOrder = {'Temel': 0, 'Orta': 1, 'İleri': 2};

Method? methodById(String id) {
  for (final m in methods) {
    if (m.id == id) return m;
  }
  return null;
}

/// Bir terimin (ör. "self-attention") bir metot sayfasına karşılık gelip gelmediği.
Method? methodForTerm(String term) {
  final t = term.toLowerCase().trim();
  for (final m in methods) {
    if (m.name.toLowerCase() == t || m.full.toLowerCase() == t || m.id == t) return m;
    for (final a in m.aliases) {
      if (a == t) return m;
    }
  }
  return null;
}

/// Haberde yanlış eşleşmeye yol açabilecek genel kelimeler.
const _genericAliases = {
  'filter', 'kernel', 'adapter', 'router', 'gating', 'generator', 'discriminator', 'residual', 'distill',
  'attention', 'transformer', 'transformers', 'encoder-decoder', 'denoising', 'chain rule', 'gradient descent',
};

/// Bir metinde (haber başlığı/özeti) adı geçen metotlar.
List<Method> methodsInText(String text) {
  final out = <Method>[];
  for (final m in methods) {
    final names = <String>{
      m.name.toLowerCase(),
      ...m.aliases.where((a) => a.length >= 4 && !_genericAliases.contains(a)),
    };
    for (final n in names) {
      if (RegExp('(^|[^a-z0-9])${RegExp.escape(n)}([^a-z0-9]|\$)', caseSensitive: false).hasMatch(text)) {
        out.add(m);
        break;
      }
    }
  }
  return out;
}

const methods = <Method>[
  // ============================================================ TEMELLER
  Method(
    id: 'convolution',
    name: 'Convolution',
    full: 'Convolution (evrişim)',
    level: 'Temel',
    group: 'Temeller',
    oneLiner: 'Küçük bir filtrenin görüntü üzerinde kayarak yerel desenleri yakalaması.',
    aliases: ['conv', 'cnn', 'cnns', 'convolutional neural network', 'kernel', 'filter'],
    intuition: [
      'Bir görüntüdeki kenar, köşe ya da doku gibi desenler yereldir: bir pikselin anlamı çoğunlukla komşularına bağlıdır. Convolution (evrişim), küçük bir kernel (çekirdek, ör. 3×3) ağırlık matrisini görüntünün her konumuna yerleştirip komşu piksellerle ağırlıklı toplam alarak bu yerel desenleri ölçer.',
      'Aynı kernel tüm konumlarda kullanıldığı için weight sharing (ağırlık paylaşımı) sağlanır: parametre sayısı görüntü boyutundan bağımsızdır ve bir kedi kulağını görüntünün neresinde olursa olsun aynı filtre yakalar. Buna translation equivariance (öteleme eşdeğerliği) denir.',
      'CNN\'lerde (evrişimli sinir ağları) bu kernel değerleri elle seçilmez, backprop ile öğrenilir. İlk katmanlar kenar ve renk geçişlerini, derin katmanlar ise göz, tekerlek gibi daha soyut parçaları yakalamayı öğrenir.',
    ],
    steps: [
      'Kernel\'i görüntünün sol üst köşesine yerleştir.',
      'Kernel altındaki her pikseli karşılık gelen ağırlıkla çarp ve hepsini topla (+ bias).',
      'Sonucu feature map\'in (öznitelik haritası) ilgili hücresine yaz.',
      'Kernel\'i stride (adım) kadar kaydır ve tekrarla. Padding (dolgu) ile kenarlar korunabilir.',
      'Çok kanallı girişte kernel tüm kanallara uzanır; C_out adet kernel, C_out kanallı çıktı üretir.',
    ],
    formula: 'Y[i,j] = Σₘ Σₙ X[i+m, j+n] · K[m,n] + b\n\nÇıktı boyutu = ⌊(N + 2P − K) / S⌋ + 1',
    formulaNote: 'N: giriş boyutu, K: kernel boyutu, P: padding, S: stride.',
    terms: [
      Term('kernel', 'Görüntü üzerinde kayan küçük ağırlık matrisi; bir deseni algılamak için öğrenilir.', 'çekirdek / filtre'),
      Term('stride', 'Kernel\'in her adımda kaç piksel kaydığı. Stride 2, çıktıyı yarıya indirir.', 'adım'),
      Term('padding', 'Kenarlara eklenen (genelde sıfır) pikseller; çıktı boyutunu korumak için kullanılır.', 'dolgu'),
      Term('feature map', 'Bir filtrenin görüntünün her konumundaki tepkisini gösteren çıktı matrisi.', 'öznitelik haritası'),
    ],
    related: ['pooling', 'receptive-field', 'resnet', 'deformable'],
  ),
  Method(
    id: 'pooling',
    name: 'Pooling',
    full: 'Pooling (havuzlama)',
    level: 'Temel',
    group: 'Temeller',
    oneLiner: 'Feature map\'i küçültüp en belirgin bilgiyi tutan özetleme işlemi.',
    aliases: ['max pooling', 'average pooling', 'global average pooling'],
    intuition: [
      'Pooling (havuzlama), feature map\'i küçük pencerelere böler ve her pencereyi tek bir sayıyla özetler. Max pooling (en büyük değer) "bu bölgede desen var mı?" sorusunu yanıtlar; average pooling (ortalama) ise bölgenin genel tepkisini alır.',
      'Böylece hem hesaplama maliyeti düşer hem de küçük kaymalara karşı dayanıklılık kazanılır: desen birkaç piksel kaysa da max değeri aynı pencerede kalır. Modern ağlarda pooling\'in yerini çoğu zaman stride 2\'li convolution alır; sınıflandırma başlığında ise global average pooling yaygındır.',
    ],
    steps: [
      'Feature map\'i (ör. 2×2) pencerelere böl.',
      'Her pencere için max veya ortalama değeri al.',
      'Sonuç, her kanal için ayrı ayrı küçültülmüş bir harita olur (kanal sayısı değişmez).',
    ],
    formula: 'MaxPool: Y[i,j] = max₍ₘ,ₙ₎∈pencere X[s·i+m, s·j+n]',
    terms: [
      Term('downsampling', 'Uzamsal çözünürlüğü azaltma işlemi.', 'alt örnekleme'),
      Term('global average pooling', 'Her kanalı tek bir ortalama değere indirger; sınıflandırma başlıklarında kullanılır.', 'küresel ortalama havuzlama'),
    ],
    related: ['convolution', 'receptive-field'],
  ),
  Method(
    id: 'backprop',
    name: 'Backpropagation',
    full: 'Backpropagation (geri yayılım)',
    level: 'Temel',
    group: 'Temeller',
    oneLiner: 'Hatanın her ağırlığa ne kadar bağlı olduğunu zincir kuralıyla hesaplamak.',
    aliases: ['backprop', 'gradient descent', 'chain rule', 'sgd'],
    intuition: [
      'Bir ağı eğitmek, loss (kayıp) fonksiyonunu küçültecek şekilde ağırlıkları ayarlamak demektir. Bunun için her ağırlığın loss üzerindeki etkisini, yani gradient\'ini (gradyan) bilmek gerekir.',
      'Backpropagation (geri yayılım), forward pass (ileri geçiş) sırasında hesaplanan ara değerleri kullanarak gradient\'leri çıktıdan girişe doğru chain rule (zincir kuralı) ile tek seferde hesaplar. Sonra optimizer (ör. SGD, Adam) ağırlıkları gradient\'in tersi yönünde küçük bir learning rate (öğrenme oranı) kadar günceller.',
    ],
    steps: [
      'Forward pass: girişten çıktıya hesapla ve loss\'u bul.',
      'Loss\'un çıktıya göre türevini al.',
      'Her katmanda zincir kuralıyla gradient\'i bir önceki katmana aktar.',
      'Her ağırlık için ∂L/∂w elde edilince optimizer ile güncelle: w ← w − η·∂L/∂w.',
    ],
    formula: '∂L/∂w = ∂L/∂y · ∂y/∂w        (zincir kuralı)\n\nw ← w − η · ∂L/∂w',
    formulaNote: 'η: learning rate.',
    terms: [
      Term('gradient', 'Bir fonksiyonun her parametreye göre kısmi türevlerinden oluşan vektör; en hızlı artış yönünü gösterir.', 'gradyan'),
      Term('loss', 'Modelin tahmininin doğrudan ne kadar uzak olduğunu ölçen sayı.', 'kayıp'),
      Term('learning rate', 'Her güncellemede ağırlıkların ne kadar değişeceğini belirleyen katsayı.', 'öğrenme oranı'),
      Term('optimizer', 'Gradient\'leri kullanarak ağırlıkları güncelleyen algoritma (SGD, Adam, AdamW).', 'eniyileyici'),
    ],
    related: ['normalization', 'resnet'],
    paper: 'Learning representations by back-propagating errors (Rumelhart et al., 1986)',
    paperUrl: 'https://www.nature.com/articles/323533a0',
  ),
  Method(
    id: 'normalization',
    name: 'BatchNorm / LayerNorm',
    full: 'Normalization (normalizasyon) katmanları',
    level: 'Temel',
    group: 'Temeller',
    oneLiner: 'Aktivasyonları ölçekleyip ortalayarak eğitimi kararlı ve hızlı hale getirmek.',
    aliases: ['batchnorm', 'batch normalization', 'layernorm', 'layer normalization', 'groupnorm', 'rmsnorm'],
    intuition: [
      'Derin ağlarda katmanlar arası akan değerlerin ölçeği eğitim sırasında sürekli değişir; bu da eğitimi yavaşlatır ve kararsızlaştırır. Normalization (normalizasyon) katmanları aktivasyonları ortalaması 0, varyansı 1 olacak şekilde standartlaştırır, ardından öğrenilebilir γ ve β ile yeniden ölçekler.',
      'Fark, istatistiğin hangi eksende hesaplandığındadır: BatchNorm batch (yığın) içindeki örnekler üzerinden kanal başına; LayerNorm ise tek bir örneğin tüm öznitelikleri üzerinden hesaplar. CNN\'lerde BatchNorm, Transformer\'larda batch boyutundan bağımsız olduğu için LayerNorm (veya RMSNorm) standarttır.',
    ],
    steps: [
      'Seçilen eksende ortalama μ ve varyans σ² hesapla.',
      'x̂ = (x − μ) / √(σ² + ε) ile standartlaştır.',
      'y = γ·x̂ + β ile öğrenilebilir ölçek ve kaydırma uygula.',
      'BatchNorm\'da inference sırasında eğitimde biriktirilen running mean/var kullanılır.',
    ],
    formula: 'y = γ · (x − μ) / √(σ² + ε) + β',
    terms: [
      Term('batch', 'Tek bir güncelleme adımında birlikte işlenen örnek grubu.', 'yığın'),
      Term('running mean', 'Eğitim boyunca biriktirilen hareketli ortalama; inference\'ta kullanılır.', 'hareketli ortalama'),
    ],
    related: ['backprop', 'resnet', 'attention'],
    paper: 'Batch Normalization (Ioffe & Szegedy, 2015)',
    paperUrl: 'https://arxiv.org/abs/1502.03167',
  ),
  Method(
    id: 'receptive-field',
    name: 'Receptive Field',
    full: 'Receptive Field (algı alanı)',
    level: 'Temel',
    group: 'Temeller',
    oneLiner: 'Bir nöronun girdi görüntüsünde "gördüğü" bölgenin büyüklüğü.',
    aliases: ['effective receptive field', 'dilated convolution', 'atrous convolution'],
    intuition: [
      'Bir feature map hücresinin değeri, girdi görüntüsünün yalnızca belli bir bölgesinden etkilenir; bu bölgeye receptive field (algı alanı) denir. Tek bir 3×3 convolution 3×3 piksel görür; iki tane üst üste 5×5, üç tane 7×7 görür.',
      'Büyük nesneleri anlamak için geniş algı alanı gerekir. Bunu artırmanın yolları: daha derin ağ, stride/pooling ile küçültme veya dilated convolution (genişletilmiş evrişim). Pratikte etkili algı alanı teorik olandan küçüktür ve merkeze yoğunlaşan Gauss benzeri bir dağılım gösterir.',
    ],
    formula: 'r_l = r_{l−1} + (k_l − 1) · Π_{i<l} s_i',
    formulaNote: 'k: kernel boyutu, s: stride. Her katman algı alanını (k−1) × önceki stride çarpımı kadar büyütür.',
    terms: [
      Term('dilated convolution', 'Kernel elemanları arasına boşluk bırakarak parametre eklemeden algı alanını büyüten convolution.', 'genişletilmiş evrişim'),
    ],
    related: ['convolution', 'pooling', 'fpn'],
    paper: 'Understanding the Effective Receptive Field (Luo et al., 2016)',
    paperUrl: 'https://arxiv.org/abs/1701.04128',
  ),

  // ============================================================ MİMARİLER
  Method(
    id: 'resnet',
    name: 'ResNet',
    full: 'Residual Network (artık bağlantılı ağ)',
    level: 'Temel',
    group: 'Mimariler',
    oneLiner: 'Skip connection ile katmanların sadece "farkı" öğrenmesini sağlayarak çok derin ağları eğitilebilir kılmak.',
    aliases: ['residual connection', 'skip connection', 'resnext', 'residual'],
    intuition: [
      'Ağlar derinleştikçe daha iyi olması beklenir, ama 2015 öncesinde 20+ katmanlı düz ağlar daha kötü sonuç veriyordu: gradient\'ler geriye doğru akarken sönümleniyor ve optimizasyon zorlaşıyordu.',
      'ResNet\'in fikri basit: bir bloğun çıktısına girişini doğrudan ekle, y = F(x) + x. Bu skip connection (atlama bağlantısı) sayesinde blok sadece residual\'ı (artık, yani gerekli düzeltmeyi) öğrenir; hiçbir şey öğrenmesi gerekmiyorsa F(x)=0 yapması yeter. Gradient de bu kısa yoldan kayıpsız akar.',
      'Bu fikir bugün neredeyse her mimaride var: Transformer bloklarındaki residual\'lar, U-Net\'teki skip\'ler ve diffusion modellerinin omurgaları ResNet\'in mirasıdır.',
    ],
    steps: [
      'Girişi x olarak sakla.',
      'x\'i 2-3 convolution + BatchNorm + ReLU katmanından geçir → F(x).',
      'Boyutlar uyuşmuyorsa x\'i 1×1 conv ile eşleştir.',
      'Çıktı: y = ReLU(F(x) + x).',
    ],
    formula: 'y = F(x, {Wᵢ}) + x',
    terms: [
      Term('skip connection', 'Bir katmanın girdisini birkaç katman sonrasına doğrudan ekleyen kısa yol.', 'atlama bağlantısı'),
      Term('vanishing gradient', 'Gradient\'lerin derin ağlarda geriye doğru giderken çok küçülüp öğrenmeyi durdurması.', 'kaybolan gradyan'),
      Term('bottleneck', '1×1 conv ile kanal sayısını düşürüp 3×3 conv sonrası geri artıran verimli blok.', 'darboğaz bloğu'),
    ],
    related: ['convolution', 'normalization', 'unet', 'backprop'],
    paper: 'Deep Residual Learning for Image Recognition (He et al., 2015)',
    paperUrl: 'https://arxiv.org/abs/1512.03385',
  ),
  Method(
    id: 'unet',
    name: 'U-Net',
    full: 'U-Net (U biçimli encoder-decoder)',
    level: 'Orta',
    group: 'Mimariler',
    oneLiner: 'Küçülterek bağlamı, büyütürken skip\'lerle detayı geri getiren U şeklinde mimari.',
    aliases: ['u-net', 'encoder-decoder', 'unet'],
    intuition: [
      'Segmentasyon gibi görevlerde hem "bu ne?" (geniş bağlam) hem de "tam olarak nerede?" (piksel hassasiyeti) sorusunu yanıtlamak gerekir. Encoder (kodlayıcı) görüntüyü adım adım küçültüp kanal sayısını artırarak anlamsal bilgiyi toplar; ama bu sırada ince uzamsal detaylar kaybolur.',
      'Decoder (kod çözücü) çözünürlüğü geri artırırken, her seviyede encoder\'ın aynı çözünürlükteki feature map\'ini skip connection ile alır ve birleştirir (concat). Böylece derin katmanların bağlamı ile sığ katmanların keskin kenar bilgisi buluşur. Şekli U harfine benzer.',
      'U-Net bugün tıbbi görüntülemenin standardı olmasının yanında Stable Diffusion gibi diffusion modellerinin de noise tahmin ağıdır.',
    ],
    steps: [
      'Encoder: her seviyede 2× conv, ardından 2×2 max pooling (çözünürlük yarı, kanal 2×).',
      'Bottleneck: en düşük çözünürlükte en zengin anlamsal temsil.',
      'Decoder: upsampling (ör. transposed conv) ile çözünürlüğü 2× artır.',
      'Aynı seviyedeki encoder çıktısını skip ile concat et, 2× conv uygula.',
      'Son katmanda 1×1 conv ile her piksel için sınıf olasılıkları üret.',
    ],
    terms: [
      Term('encoder', 'Girdiyi daha kompakt, anlamsal bir temsile dönüştüren kısım.', 'kodlayıcı'),
      Term('decoder', 'Kompakt temsilden yüksek çözünürlüklü çıktı üreten kısım.', 'kod çözücü'),
      Term('upsampling', 'Uzamsal çözünürlüğü artırma işlemi.', 'üst örnekleme'),
      Term('semantic segmentation', 'Her pikseli bir sınıfa atama görevi.', 'anlamsal bölütleme'),
    ],
    related: ['resnet', 'fpn', 'diffusion', 'sam'],
    paper: 'U-Net: Convolutional Networks for Biomedical Image Segmentation (Ronneberger et al., 2015)',
    paperUrl: 'https://arxiv.org/abs/1505.04597',
  ),
  Method(
    id: 'fpn',
    name: 'FPN',
    full: 'Feature Pyramid Network (öznitelik piramidi ağı)',
    level: 'Orta',
    group: 'Mimariler',
    oneLiner: 'Farklı ölçeklerdeki nesneler için her çözünürlükte anlamca zengin feature map üretmek.',
    aliases: ['feature pyramid', 'feature pyramid network', 'multi-scale'],
    intuition: [
      'Bir görüntüde hem çok küçük hem çok büyük nesneler olabilir. Backbone\'un (omurga ağ) sığ katmanları yüksek çözünürlüklü ama anlamca zayıf, derin katmanları ise anlamca güçlü ama düşük çözünürlüklüdür.',
      'FPN, derin katmandaki güçlü anlamsal bilgiyi top-down (yukarıdan aşağı) bir yolla upsample edip, lateral connection (yanal bağlantı) ile aynı çözünürlükteki sığ katmanla toplar. Sonuçta her ölçekte hem keskin hem anlamlı feature map\'ler elde edilir; küçük nesneler yüksek çözünürlüklü seviyede, büyükler düşük çözünürlüklü seviyede tespit edilir.',
    ],
    steps: [
      'Backbone\'dan C2…C5 feature map\'lerini al (stride 4, 8, 16, 32).',
      'C5\'e 1×1 conv uygula → P5.',
      'P5\'i 2× upsample et, 1×1 conv\'lu C4 ile topla → P4; aynı şekilde P3, P2.',
      'Her Pᵢ\'ye 3×3 conv uygulayıp detection head\'leri bu seviyelere bağla.',
    ],
    terms: [
      Term('backbone', 'Görüntüden genel amaçlı öznitelik çıkaran ana ağ (ResNet, ViT…).', 'omurga ağ'),
      Term('lateral connection', 'Aynı çözünürlükteki encoder özniteliğini piramide ekleyen bağlantı.', 'yanal bağlantı'),
      Term('detection head', 'Feature map\'ten kutu ve sınıf tahmini üreten son katmanlar.', 'tespit başlığı'),
    ],
    related: ['resnet', 'unet', 'yolo', 'anchors'],
    paper: 'Feature Pyramid Networks for Object Detection (Lin et al., 2016)',
    paperUrl: 'https://arxiv.org/abs/1612.03144',
  ),
  Method(
    id: 'attention',
    name: 'Self-Attention',
    full: 'Self-Attention (öz-dikkat)',
    level: 'Orta',
    group: 'Mimariler',
    oneLiner: 'Her öğenin diğer tüm öğelere ne kadar "bakacağına" içerikten karar vermesi.',
    aliases: ['attention', 'self-attention', 'cross-attention', 'multi-head attention', 'transformer', 'transformers', 'qkv'],
    intuition: [
      'Convolution sadece komşulara bakar. Self-attention (öz-dikkat) ise her token\'ın (birim, ör. kelime ya da görüntü yaması) dizideki tüm token\'larla doğrudan etkileşmesini sağlar ve kime ne kadar dikkat edeceğini sabit bir kernel yerine içeriğe göre dinamik olarak hesaplar.',
      'Her token üç vektöre dönüştürülür: Query (sorgu, "ne arıyorum?"), Key (anahtar, "bende ne var?") ve Value (değer, "ne aktaracağım?"). Bir token\'ın Query\'si ile diğerlerinin Key\'leri arasındaki benzerlik (dot product), softmax ile olasılık dağılımına çevrilir; çıktı, Value\'ların bu ağırlıklarla ortalamasıdır.',
      'Multi-head attention (çok başlı dikkat) bunu paralel olarak birkaç farklı alt uzayda yapar: bir head renk benzerliğine, bir diğeri uzamsal yakınlığa odaklanabilir. Maliyeti token sayısının karesiyle (O(N²)) büyür; bu yüzden yüksek çözünürlüklü görüntülerde verimli varyantlar (window, deformable, linear attention) geliştirilmiştir.',
    ],
    steps: [
      'Girdi X\'ten öğrenilebilir matrislerle Q = XW_Q, K = XW_K, V = XW_V üret.',
      'Benzerlik skorları: S = QKᵀ / √d_k (ölçekleme, softmax\'ın doymasını önler).',
      'A = softmax(S): her satır, bir token\'ın dikkat dağılımıdır (toplamı 1).',
      'Çıktı = A·V; multi-head\'de head\'ler birleştirilip W_O ile projekte edilir.',
    ],
    formula: 'Attention(Q, K, V) = softmax( QKᵀ / √d_k ) · V',
    formulaNote: 'd_k: key vektör boyutu. Cross-attention\'da Q bir diziden, K ve V başka bir diziden gelir.',
    terms: [
      Term('token', 'Modelin işlediği temel birim: bir kelime parçası ya da bir görüntü yaması.', 'jeton / birim'),
      Term('query', 'Bir token\'ın diğerlerinde ne aradığını temsil eden vektör.', 'sorgu'),
      Term('key', 'Bir token\'ın kendini nasıl tanıttığını temsil eden vektör.', 'anahtar'),
      Term('value', 'Dikkat edildiğinde aktarılan bilgi vektörü.', 'değer'),
      Term('softmax', 'Bir sayı vektörünü toplamı 1 olan olasılık dağılımına çeviren fonksiyon.', 'yumuşak maksimum'),
    ],
    related: ['vit', 'detr', 'deformable', 'clip', 'moe'],
    paper: 'Attention Is All You Need (Vaswani et al., 2017)',
    paperUrl: 'https://arxiv.org/abs/1706.03762',
  ),
  Method(
    id: 'vit',
    name: 'ViT',
    full: 'Vision Transformer (görüntü dönüştürücü)',
    level: 'Orta',
    group: 'Mimariler',
    oneLiner: 'Görüntüyü yamalara bölüp bir kelime dizisi gibi Transformer\'a vermek.',
    aliases: ['vision transformer', 'vision transformers', 'vits', 'patch embedding', 'swin'],
    intuition: [
      'Transformer\'lar dil için tasarlanmıştı; ViT\'in fikri görüntüyü de bir "cümle" gibi ele almak. Görüntü sabit boyutlu patch\'lere (yama, ör. 16×16) bölünür; her patch düzleştirilip doğrusal bir katmanla bir embedding (gömme) vektörüne dönüştürülür.',
      'Transformer sıralamayı bilmediği için her patch\'e konumunu kodlayan bir positional embedding (konum gömmesi) eklenir. Başa öğrenilebilir bir [CLS] token\'ı konur; self-attention katmanlarından sonra bu token tüm görüntünün özetini taşır ve sınıflandırma için kullanılır.',
      'CNN\'lerin yerellik gibi hazır varsayımları (inductive bias) olmadığından ViT küçük veriyle zorlanır ama büyük veriyle (veya DINO gibi self-supervised ön eğitimle) çok güçlü hale gelir. Bugün SAM, CLIP ve çoğu VLM\'in görüntü encoder\'ı ViT tabanlıdır.',
    ],
    steps: [
      'H×W görüntüyü P×P patch\'lere böl → N = HW/P² patch.',
      'Her patch\'i düzleştir ve linear projection ile D boyutlu vektöre çevir.',
      'Başa [CLS] token ekle, tüm token\'lara positional embedding topla.',
      'L adet Transformer bloğundan (LayerNorm → Multi-Head Attention → MLP, residual\'larla) geçir.',
      '[CLS] çıktısından sınıf tahmini yap (veya tüm token\'ları dense görevler için kullan).',
    ],
    formula: 'N = (H · W) / P²        z₀ = [x_cls; x¹E; x²E; …; xᴺE] + E_pos',
    terms: [
      Term('patch', 'Görüntünün eşit boyutlu karelere bölünmüş her bir parçası.', 'yama'),
      Term('embedding', 'Bir öğeyi sabit boyutlu, öğrenilebilir bir vektörle temsil etme.', 'gömme'),
      Term('positional embedding', 'Token\'ın dizideki/görüntüdeki konumunu kodlayan vektör.', 'konum gömmesi'),
      Term('inductive bias', 'Mimarinin veriye dair önceden kabul ettiği varsayımlar (ör. yerellik).', 'tümevarımsal önyargı'),
    ],
    related: ['attention', 'dino', 'clip', 'sam'],
    paper: 'An Image is Worth 16x16 Words (Dosovitskiy et al., 2020)',
    paperUrl: 'https://arxiv.org/abs/2010.11929',
  ),
  Method(
    id: 'mamba',
    name: 'Mamba / SSM',
    full: 'State Space Models (durum uzayı modelleri)',
    level: 'İleri',
    group: 'Mimariler',
    oneLiner: 'Uzun dizileri attention\'ın karesel maliyeti olmadan, doğrusal zamanda işleyen seçici durum modeli.',
    aliases: ['mamba', 'ssm', 'state space model', 'state-space model', 'vision mamba'],
    intuition: [
      'Attention\'ın maliyeti token sayısının karesiyle büyür; yüksek çözünürlüklü görüntüler ve uzun videolar için bu pahalıdır. State Space Model (durum uzayı modeli), diziyi bir RNN gibi sabit boyutlu bir hidden state (gizli durum) üzerinden adım adım işler; maliyet dizi uzunluğuyla doğrusal artar.',
      'Mamba\'nın katkısı selective scan (seçici tarama): durum güncelleme parametrelerini girdiye bağlı yapar, böylece model neyi hatırlayıp neyi unutacağına içerikten karar verir. Donanım dostu paralel tarama algoritmasıyla GPU\'da hızlı çalışır. Görüntüde Vision Mamba gibi varyantlar patch dizisini birkaç yönde tarayarak uygular.',
    ],
    formula: 'h_t = Ā_t · h_{t−1} + B̄_t · x_t\ny_t = C_t · h_t',
    formulaNote: 'Mamba\'da Ā, B̄, C girdiye bağlıdır (selective).',
    terms: [
      Term('hidden state', 'Dizinin o ana kadarki özetini tutan sabit boyutlu vektör.', 'gizli durum'),
      Term('selective scan', 'Durum güncellemesinin girdiye göre değiştiği, paralel hesaplanabilen tarama.', 'seçici tarama'),
    ],
    related: ['attention', 'vit'],
    paper: 'Mamba: Linear-Time Sequence Modeling with Selective State Spaces (Gu & Dao, 2023)',
    paperUrl: 'https://arxiv.org/abs/2312.00752',
  ),

  // ============================================================ TESPİT & SEGMENTASYON
  Method(
    id: 'iou',
    name: 'IoU',
    full: 'Intersection over Union (kesişim / birleşim)',
    level: 'Temel',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'İki kutunun ne kadar örtüştüğünü 0 ile 1 arasında ölçen metrik.',
    aliases: ['intersection over union', 'jaccard', 'giou', 'mAP'],
    intuition: [
      'Bir tespit kutusu ne kadar doğru? IoU, tahmin edilen kutu ile gerçek kutunun kesişim alanını, birleşim alanına böler. Tam örtüşme 1, hiç örtüşmeme 0 verir.',
      'Tespit değerlendirmesinde bir tahmin genellikle IoU ≥ 0.5 ise "doğru" sayılır; COCO metriği mAP@[.5:.95] ise 0.5\'ten 0.95\'e kadar farklı eşiklerin ortalamasını alır. IoU ayrıca NMS\'te çakışan kutuları elemek ve eğitimde anchor\'ları gerçek kutularla eşleştirmek için kullanılır. GIoU, DIoU gibi varyantlar örtüşme olmadığında da anlamlı gradient veren loss\'lar olarak kullanılır.',
    ],
    steps: [
      'Kesişim kutusunu bul: x1 = max(a.x1, b.x1), y1 = max(…), x2 = min(…), y2 = min(…).',
      'Kesişim alanı = max(0, x2−x1) · max(0, y2−y1).',
      'Birleşim = alan(A) + alan(B) − kesişim.',
      'IoU = kesişim / birleşim.',
    ],
    formula: 'IoU = |A ∩ B| / |A ∪ B|',
    terms: [
      Term('bounding box', 'Bir nesneyi çevreleyen eksen hizalı dikdörtgen.', 'sınırlayıcı kutu'),
      Term('mAP', 'Tüm sınıflar ve eşikler üzerinden ortalama hassasiyet; tespit modellerinin ana metriği.', 'ortalama hassasiyet ortalaması'),
      Term('ground truth', 'Veri setindeki doğru (etiketlenmiş) cevap.', 'gerçek etiket'),
    ],
    related: ['nms', 'anchors', 'yolo'],
  ),
  Method(
    id: 'nms',
    name: 'NMS',
    full: 'Non-Maximum Suppression (maksimum olmayanı bastırma)',
    level: 'Temel',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'Aynı nesne için üretilen çakışan kutulardan sadece en güvenlisini bırakmak.',
    aliases: ['non-maximum suppression', 'soft-nms'],
    intuition: [
      'Dedektörler aynı nesne için genellikle birbirine çok yakın onlarca kutu üretir. NMS bunları temizler: en yüksek confidence score\'a (güven skoru) sahip kutuyu seçer, onunla IoU\'su eşiği (ör. 0.5) aşan diğer kutuları siler ve kalanlarla tekrarlar.',
      'Basit ve etkilidir ama el ayarlı bir eşiğe bağlıdır ve iç içe geçmiş gerçek nesneleri yanlışlıkla silebilir. Soft-NMS kutuları silmek yerine skorlarını düşürür. DETR gibi set prediction (küme tahmini) yapan modeller ise eğitimde birebir eşleştirme kullandığı için NMS\'e hiç ihtiyaç duymaz.',
    ],
    steps: [
      'Kutuları confidence score\'a göre büyükten küçüğe sırala.',
      'En yüksek skorlu kutuyu seç, sonuç listesine ekle.',
      'Seçilen kutuyla IoU > eşik olan tüm kutuları listeden çıkar.',
      'Liste boşalana kadar tekrarla (sınıf başına ayrı ayrı uygulanır).',
    ],
    terms: [
      Term('confidence score', 'Modelin bir kutunun doğru nesneyi içerdiğine dair güveni (0-1).', 'güven skoru'),
      Term('threshold', 'Bir kararın verildiği sınır değer.', 'eşik'),
    ],
    related: ['iou', 'yolo', 'detr'],
  ),
  Method(
    id: 'anchors',
    name: 'Anchor Boxes',
    full: 'Anchor Boxes (çapa kutuları)',
    level: 'Orta',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'Önceden tanımlı kutu şablonları etrafında sadece küçük düzeltmeleri öğrenmek.',
    aliases: ['anchor', 'anchor box', 'anchor-free', 'faster r-cnn', 'region proposal network', 'rpn'],
    intuition: [
      'Bir kutuyu sıfırdan (x, y, w, h) tahmin etmek zordur. Anchor box\'lar, feature map\'in her konumuna yerleştirilen farklı boyut ve en-boy oranlarındaki hazır kutu şablonlarıdır. Model, her anchor için "burada nesne var mı?" ve "anchor\'ı ne kadar kaydırıp ölçeklemeliyim?" sorularını yanıtlar.',
      'Eğitimde her anchor, IoU\'su en yüksek gerçek kutuyla eşleştirilir. Faster R-CNN ve erken YOLO sürümleri bu yaklaşımı kullanır. FCOS ve YOLOv8 gibi anchor-free (çapasız) yöntemler ise doğrudan nokta merkezli tahmin yaparak anchor tasarımı yükünü ortadan kaldırır.',
    ],
    formula: 'x = xₐ + tₓ·wₐ    y = yₐ + t_y·hₐ\nw = wₐ·e^{t_w}    h = hₐ·e^{t_h}',
    formulaNote: 'Model tₓ, t_y, t_w, t_h ofsetlerini öğrenir.',
    terms: [
      Term('anchor-free', 'Önceden tanımlı kutular yerine noktalardan doğrudan kutu tahmin eden yaklaşım.', 'çapasız'),
      Term('aspect ratio', 'Genişliğin yüksekliğe oranı.', 'en-boy oranı'),
    ],
    related: ['iou', 'yolo', 'fpn'],
    paper: 'Faster R-CNN (Ren et al., 2015)',
    paperUrl: 'https://arxiv.org/abs/1506.01497',
  ),
  Method(
    id: 'yolo',
    name: 'YOLO',
    full: 'You Only Look Once',
    level: 'Orta',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'Görüntüye tek bir bakışta tüm nesneleri gerçek zamanlı tespit eden tek aşamalı dedektör.',
    aliases: ['yolov8', 'yolov5', 'one-stage detector', 'single-stage detector'],
    intuition: [
      'Erken dedektörler önce aday bölgeler önerip sonra her birini ayrı ayrı sınıflandırıyordu (two-stage, iki aşamalı); bu yavaştı. YOLO tespiti tek bir regression (regresyon) problemine çevirir: ağ, görüntüyü bir kez işleyip tüm kutuları ve sınıf olasılıklarını aynı anda çıkarır.',
      'Görüntü bir ızgaraya bölünür; nesnenin merkezi hangi hücreye düşüyorsa o hücre o nesneden sorumludur. Modern sürümler (v5, v8 ve sonrası) FPN benzeri çok ölçekli bir neck (boyun), anchor-free başlıklar ve gelişmiş veri artırma kullanır; çıktı NMS ile temizlenir. Hız/doğruluk dengesi sayesinde endüstride en yaygın dedektör ailesidir.',
    ],
    steps: [
      'Backbone ile öznitelik çıkar (CSP/ResNet benzeri).',
      'Neck (FPN/PAN) ile farklı ölçekleri birleştir.',
      'Her ölçekte, her konum için kutu, objectness (nesnellik) ve sınıf skorları tahmin et.',
      'Skor eşiği ve NMS ile son kutuları seç.',
    ],
    terms: [
      Term('one-stage detector', 'Bölge önerisi aşaması olmadan doğrudan kutu tahmin eden dedektör.', 'tek aşamalı dedektör'),
      Term('neck', 'Backbone ile head arasında farklı ölçekleri birleştiren ara katmanlar.', 'boyun'),
      Term('objectness', 'Bir konumda herhangi bir nesne bulunma olasılığı.', 'nesnellik'),
    ],
    related: ['anchors', 'nms', 'fpn', 'iou'],
    paper: 'You Only Look Once (Redmon et al., 2015)',
    paperUrl: 'https://arxiv.org/abs/1506.02640',
  ),
  Method(
    id: 'detr',
    name: 'DETR',
    full: 'DEtection TRansformer',
    level: 'İleri',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'Tespiti bir küme tahmini olarak ele alıp anchor ve NMS\'i ortadan kaldıran Transformer dedektör.',
    aliases: ['detection transformer', 'rt-detr', 'deformable detr', 'object queries', 'hungarian matching'],
    intuition: [
      'DETR, tespiti "N adet nesneden oluşan bir küme tahmin et" problemi olarak yeniden tanımlar. Bir CNN backbone ve Transformer encoder görüntü özniteliklerini işler; decoder\'a ise sabit sayıda (ör. 100) öğrenilebilir object query (nesne sorgusu) verilir. Her query cross-attention ile görüntüye bakıp bir nesneyi ya da "nesne yok"u tahmin eder.',
      'Eğitimde tahminler gerçek kutularla Hungarian matching (Macar eşleştirmesi) algoritmasıyla birebir eşleştirilir. Her nesne tam olarak bir query\'ye atandığı için tekrar eden kutular oluşmaz ve NMS gerekmez. İlk sürüm yavaş yakınsıyordu; Deformable DETR, DINO-DETR ve RT-DETR bu sorunu çözerek DETR ailesini gerçek zamanlı ve SOTA seviyeye taşıdı.',
    ],
    steps: [
      'CNN backbone → feature map; positional encoding ekle.',
      'Transformer encoder ile global bağlamı modelle.',
      'N object query decoder\'da self- ve cross-attention ile güncellenir.',
      'Her query için FFN ile (sınıf, kutu) tahmini.',
      'Hungarian matching ile eşleştir, sınıf + L1 + GIoU loss hesapla.',
    ],
    terms: [
      Term('object query', 'Decoder\'a verilen ve her biri bir nesneyi bulmakla görevli öğrenilebilir vektör.', 'nesne sorgusu'),
      Term('Hungarian matching', 'İki küme arasında toplam maliyeti en aza indiren birebir eşleştirme algoritması.', 'Macar eşleştirmesi'),
      Term('set prediction', 'Sırasız bir çıktı kümesini doğrudan tahmin etme.', 'küme tahmini'),
    ],
    related: ['attention', 'nms', 'deformable', 'yolo'],
    paper: 'End-to-End Object Detection with Transformers (Carion et al., 2020)',
    paperUrl: 'https://arxiv.org/abs/2005.12872',
  ),
  Method(
    id: 'deformable',
    name: 'Deformable Conv / Attention',
    full: 'Deformable Convolution & Attention (biçim değiştirebilen)',
    level: 'İleri',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'Sabit ızgara yerine, nereye bakacağını öğrenen örnekleme noktaları.',
    aliases: ['deformable convolution', 'deformable attention', 'dcn', 'dcnv2', 'deformable conv'],
    intuition: [
      'Standart convolution her zaman sabit, kare bir ızgaradan örnek alır; ama nesneler döner, eğilir, ölçeklenir. Deformable convolution, her örnekleme noktasına öğrenilebilir bir offset (kayma) ekler; ofsetler ayrı bir küçük conv katmanı tarafından girdiye göre tahmin edilir. Böylece kernel nesnenin şekline uyum sağlar.',
      'Deformable attention aynı fikri attention\'a uygular: bir query tüm token\'lara bakmak yerine, referans noktası etrafında öğrenilmiş az sayıda (ör. 4) noktadan örnek alır. Bu, maliyeti O(N²)\'den neredeyse doğrusal seviyeye indirir ve çok ölçekli feature map\'lerde çalışmayı mümkün kılar; Deformable DETR\'ın hızlı yakınsamasının anahtarıdır.',
    ],
    formula: 'y(p) = Σₖ wₖ · x(p + pₖ + Δpₖ) · Δmₖ',
    formulaNote: 'pₖ: sabit ızgara konumu, Δpₖ: öğrenilen offset, Δmₖ: öğrenilen modülasyon ağırlığı (DCNv2).',
    terms: [
      Term('offset', 'Örnekleme noktasının sabit ızgaradan ne kadar kaydırılacağı.', 'kayma'),
      Term('bilinear interpolation', 'Tam sayı olmayan bir konumdaki değeri çevresindeki 4 pikselden hesaplama.', 'çift doğrusal enterpolasyon'),
    ],
    related: ['convolution', 'attention', 'detr'],
    paper: 'Deformable Convolutional Networks (Dai et al., 2017)',
    paperUrl: 'https://arxiv.org/abs/1703.06211',
  ),
  Method(
    id: 'sam',
    name: 'SAM',
    full: 'Segment Anything Model',
    level: 'İleri',
    group: 'Tespit & Segmentasyon',
    oneLiner: 'Bir nokta, kutu veya metinle istenen her nesneyi sıfır-atış bölütleyen temel model.',
    aliases: ['segment anything', 'sam 2', 'sam2', 'promptable segmentation'],
    intuition: [
      'SAM, segmentasyonu bir promptable (komutla yönlendirilebilir) görev olarak tanımlar: kullanıcı bir nokta tıklar, bir kutu çizer veya kaba bir maske verir; model o nesnenin maskesini üretir. 1 milyardan fazla maskeyle eğitildiği için daha önce görmediği nesnelerde de zero-shot (sıfır-atış) çalışır.',
      'Mimari üç parçalıdır: ağır bir ViT image encoder (görüntü başına bir kez çalışır), hafif bir prompt encoder ve milisaniyeler içinde çalışan bir mask decoder. Bu ayrım sayesinde görüntü bir kez kodlandıktan sonra etkileşimli olarak anında maskeler alınabilir. Belirsiz prompt\'larda (ör. bir gömleğe tıklama: gömlek mi kişi mi?) birden fazla maske önerir. SAM 2 bunu videoya, bellek mekanizmasıyla genişletir.',
    ],
    steps: [
      'Görüntüyü ViT encoder\'dan geçir → image embedding (bir kez).',
      'Prompt\'u (nokta/kutu/maske) prompt encoder ile kodla.',
      'Mask decoder, iki yönlü cross-attention ile prompt ve görüntüyü birleştirir.',
      '3 aday maske + her biri için IoU tahmini üret; en iyisini seç.',
    ],
    terms: [
      Term('zero-shot', 'Modelin özel olarak eğitilmediği görevde/sınıfta ek eğitim olmadan çalışması.', 'sıfır-atış'),
      Term('prompt', 'Modele ne istendiğini anlatan girdi (nokta, kutu, metin).', 'komut / yönlendirme'),
      Term('foundation model', 'Çok büyük veriyle eğitilip pek çok göreve uyarlanabilen genel amaçlı model.', 'temel model'),
    ],
    related: ['vit', 'unet', 'attention', 'clip'],
    paper: 'Segment Anything (Kirillov et al., 2023)',
    paperUrl: 'https://arxiv.org/abs/2304.02643',
  ),

  // ============================================================ ÜRETKEN MODELLER
  Method(
    id: 'vae',
    name: 'VAE',
    full: 'Variational Autoencoder (varyasyonel otokodlayıcı)',
    level: 'Orta',
    group: 'Üretken Modeller',
    oneLiner: 'Veriyi düzenli bir latent uzaya sıkıştırıp oradan yeni örnekler üretebilen model.',
    aliases: ['variational autoencoder', 'autoencoder', 'latent space', 'vq-vae', 'kl divergence'],
    intuition: [
      'Sıradan bir autoencoder (otokodlayıcı) girdiyi küçük bir latent (gizil) vektöre sıkıştırıp geri açmayı öğrenir; ama latent uzay düzensizdir, rastgele bir noktadan anlamlı görüntü çıkmaz. VAE, encoder\'ın tek bir nokta yerine bir olasılık dağılımı (ortalama μ ve varyans σ) üretmesini ve bu dağılımın standart normale yakın olmasını zorlar.',
      'Loss iki parçalıdır: reconstruction loss (yeniden oluşturma kaybı) görüntünün iyi geri açılmasını, KL divergence (KL ıraksaması) ise latent uzayın düzenli kalmasını sağlar. Sonuçta latent uzayda yürüyerek yumuşak geçişler elde edilir. Stable Diffusion, diffusion işlemini piksel yerine bir VAE\'nin latent uzayında yapar: "latent diffusion" adı buradan gelir.',
    ],
    steps: [
      'Encoder girdiden μ ve log σ² üretir.',
      'Reparameterization trick: z = μ + σ·ε, ε ~ N(0, I).',
      'Decoder z\'den görüntüyü yeniden üretir.',
      'Loss = reconstruction + β·KL(q(z|x) ‖ N(0, I)).',
    ],
    formula: 'L = E[ log p(x|z) ] − KL( q(z|x) ‖ p(z) )\nz = μ + σ ⊙ ε,   ε ~ N(0, I)',
    terms: [
      Term('latent space', 'Verinin sıkıştırılmış, anlamsal temsillerinin bulunduğu uzay.', 'gizil uzay'),
      Term('KL divergence', 'İki olasılık dağılımının birbirinden ne kadar farklı olduğunun ölçüsü.', 'KL ıraksaması'),
      Term('reparameterization trick', 'Rastgele örneklemeyi türevlenebilir hale getiren yeniden yazım.', 'yeniden parametreleme hilesi'),
    ],
    related: ['diffusion', 'gan', 'unet'],
    paper: 'Auto-Encoding Variational Bayes (Kingma & Welling, 2013)',
    paperUrl: 'https://arxiv.org/abs/1312.6114',
  ),
  Method(
    id: 'gan',
    name: 'GAN',
    full: 'Generative Adversarial Network (çekişmeli üretici ağ)',
    level: 'Orta',
    group: 'Üretken Modeller',
    oneLiner: 'Bir üretici ile bir ayırt edicinin birbirine karşı yarışarak gerçekçi görüntü üretmesi.',
    aliases: ['generative adversarial network', 'stylegan', 'discriminator', 'generator'],
    intuition: [
      'GAN iki ağdan oluşur: generator (üretici) rastgele gürültüden sahte görüntü üretir; discriminator (ayırt edici) bir görüntünün gerçek mi sahte mi olduğunu tahmin eder. Generator, discriminator\'ı kandırmaya; discriminator ise kandırılmamaya çalışır. Bu minimax oyunu ilerledikçe sahteler gerçeğe yaklaşır.',
      'GAN\'lar tek adımda örnek ürettiği için çok hızlıdır ve StyleGAN ile yüz üretiminde çarpıcı sonuçlar verdi. Ancak eğitimi kararsızdır ve mode collapse (mod çöküşü, hep benzer örnekler üretme) yaşanabilir. Görüntü üretiminde liderliği büyük ölçüde diffusion modellerine bıraktı; yine de adversarial loss, süper çözünürlük ve diffusion distillation gibi yerlerde hâlâ kullanılır.',
    ],
    formula: 'min_G max_D  E[ log D(x) ] + E[ log(1 − D(G(z))) ]',
    terms: [
      Term('generator', 'Gürültüden sahte veri üreten ağ.', 'üretici'),
      Term('discriminator', 'Gerçek ve sahte veriyi ayırt etmeye çalışan ağ.', 'ayırt edici'),
      Term('mode collapse', 'Üreticinin veri çeşitliliğini yakalayamayıp hep benzer çıktılar üretmesi.', 'mod çöküşü'),
    ],
    related: ['vae', 'diffusion', 'distillation'],
    paper: 'Generative Adversarial Nets (Goodfellow et al., 2014)',
    paperUrl: 'https://arxiv.org/abs/1406.2661',
  ),
  Method(
    id: 'diffusion',
    name: 'Diffusion',
    full: 'Diffusion Models (yayılım modelleri)',
    level: 'Orta',
    group: 'Üretken Modeller',
    oneLiner: 'Görüntüyü adım adım gürültüye boğmayı ve bu süreci tersine çevirmeyi öğrenmek.',
    aliases: ['diffusion model', 'diffusion models', 'ddpm', 'ddim', 'latent diffusion', 'stable diffusion', 'denoising', 'score-based'],
    intuition: [
      'Forward process (ileri süreç): gerçek bir görüntüye T adım boyunca (ör. 1000) azar azar Gauss gürültüsü eklenir; sonunda saf gürültü kalır. Bu süreç sabittir, öğrenilmez.',
      'Reverse process (geri süreç): bir sinir ağı (genelde U-Net veya DiT), gürültülü görüntüye ve adım numarasına bakıp eklenmiş gürültüyü tahmin etmeyi öğrenir. Üretim sırasında saf gürültüden başlanır ve her adımda tahmin edilen gürültünün bir kısmı çıkarılarak (denoising) yavaş yavaş net bir görüntüye ulaşılır.',
      'Metin koşullu üretimde metin embedding\'i cross-attention ile ağa verilir; classifier-free guidance (sınıflandırıcısız yönlendirme) ise koşullu ve koşulsuz tahminlerin farkını büyüterek prompt\'a sadakati artırır. Latent diffusion, işlemi VAE latent uzayında yaparak maliyeti büyük ölçüde düşürür.',
    ],
    steps: [
      'Eğitim: görüntü x₀, rastgele adım t ve gürültü ε seç.',
      'x_t = √ᾱ_t · x₀ + √(1−ᾱ_t) · ε ile gürültülü görüntüyü tek adımda oluştur.',
      'Ağ ε_θ(x_t, t) gürültüyü tahmin eder; loss = ‖ε − ε_θ‖².',
      'Üretim: x_T ~ N(0, I)\'den başla, T→0 adımlarında tahmini gürültüyü çıkar.',
    ],
    formula: 'x_t = √ᾱ_t · x₀ + √(1 − ᾱ_t) · ε\n\nL = E ‖ ε − ε_θ(x_t, t) ‖²',
    formulaNote: 'ᾱ_t: t adımına kadar korunan sinyal oranı (noise schedule ile belirlenir).',
    terms: [
      Term('denoising', 'Gürültülü bir sinyalden gürültüyü ayıklama.', 'gürültü giderme'),
      Term('noise schedule', 'Her adımda ne kadar gürültü ekleneceğini belirleyen plan.', 'gürültü takvimi'),
      Term('classifier-free guidance', 'Koşullu ve koşulsuz tahmin farkını ölçekleyerek prompt\'a uyumu artırma.', 'sınıflandırıcısız yönlendirme'),
      Term('DiT', 'Diffusion için U-Net yerine Transformer kullanan omurga (Diffusion Transformer).', 'difüzyon dönüştürücü'),
    ],
    related: ['unet', 'vae', 'flow-matching', 'attention', 'clip'],
    paper: 'Denoising Diffusion Probabilistic Models (Ho et al., 2020)',
    paperUrl: 'https://arxiv.org/abs/2006.11239',
  ),
  Method(
    id: 'flow-matching',
    name: 'Flow Matching',
    full: 'Flow Matching / Rectified Flow (akış eşleme)',
    level: 'İleri',
    group: 'Üretken Modeller',
    oneLiner: 'Gürültüden veriye giden düz bir yolun hız alanını öğrenerek daha az adımda üretim.',
    aliases: ['rectified flow', 'flow-matching', 'continuous normalizing flow'],
    intuition: [
      'Diffusion, gürültüden veriye eğri büklüm bir yol izler; bu yüzden çok adım gerekir. Flow matching, gürültü örneği x₀ ile veri örneği x₁ arasında doğrusal bir interpolasyon tanımlar: x_t = (1−t)·x₀ + t·x₁. Bu yol boyunca hareketin hızı (velocity, hız) sabittir: x₁ − x₀.',
      'Bir ağ, herhangi bir x_t ve t için bu hızı tahmin etmeyi öğrenir. Üretimde gürültüden başlanır ve öğrenilen velocity field (hız alanı) bir ODE (adi diferansiyel denklem) çözücüyle takip edilir. Yollar daha düz olduğu için daha az adımda kaliteli sonuç alınır. Stable Diffusion 3 ve FLUX gibi güncel modeller bu yaklaşımı kullanır.',
    ],
    formula: 'x_t = (1 − t) · x₀ + t · x₁\n\nL = E ‖ v_θ(x_t, t) − (x₁ − x₀) ‖²',
    terms: [
      Term('velocity field', 'Uzaydaki her nokta ve zaman için hareket yönünü veren vektör alanı.', 'hız alanı'),
      Term('ODE', 'Bir büyüklüğün zamana göre değişimini tanımlayan denklem; üretimde sayısal olarak çözülür.', 'adi diferansiyel denklem'),
    ],
    related: ['diffusion', 'vae'],
    paper: 'Flow Matching for Generative Modeling (Lipman et al., 2022)',
    paperUrl: 'https://arxiv.org/abs/2210.02747',
  ),

  // ============================================================ 3D & SAHNE
  Method(
    id: 'nerf',
    name: 'NeRF',
    full: 'Neural Radiance Fields (sinirsel ışınım alanları)',
    level: 'İleri',
    group: '3D & Sahne',
    oneLiner: 'Bir sahneyi, her 3D nokta için renk ve yoğunluk veren bir sinir ağı olarak saklamak.',
    aliases: ['neural radiance field', 'neural radiance fields', 'nerfs', 'volume rendering', 'instant-ngp'],
    intuition: [
      'Bir sahnenin farklı açılardan çekilmiş fotoğraflarından yeni bakış açıları üretmek (novel view synthesis, yeni görüş sentezi) istiyoruz. NeRF sahneyi bir MLP\'nin ağırlıklarında saklar: ağ, bir 3D konum (x, y, z) ve bakış yönü verildiğinde o noktanın rengini ve yoğunluğunu (density) döndürür.',
      'Bir piksel üretmek için kameradan o piksele bir ışın gönderilir, ışın boyunca noktalar örneklenir ve ağdan gelen renkler yoğunluklarına göre volume rendering (hacim işleme) ile birleştirilir. Bu süreç türevlenebilir olduğundan ağ, sadece fotoğraflarla, üretilen piksellerin gerçeklerle farkını küçülterek eğitilir. Kalitesi yüksektir ama piksel başına yüzlerce ağ çağrısı gerektiği için yavaştır.',
    ],
    formula: 'C(r) = Σᵢ Tᵢ · (1 − e^{−σᵢ δᵢ}) · cᵢ,    Tᵢ = e^{−Σⱼ<ᵢ σⱼ δⱼ}',
    formulaNote: 'σ: yoğunluk, c: renk, δ: örnekler arası mesafe, T: o noktaya kadar geçirgenlik.',
    terms: [
      Term('novel view synthesis', 'Bir sahnenin hiç çekilmemiş açılardan görüntüsünü üretme.', 'yeni görüş sentezi'),
      Term('volume rendering', 'Işın boyunca renk ve yoğunlukları birleştirerek piksel rengi hesaplama.', 'hacim işleme'),
      Term('positional encoding', 'Koordinatları sinüs/kosinüs ile yüksek frekanslı özniteliklere çevirme.', 'konum kodlaması'),
    ],
    related: ['gaussian-splatting'],
    paper: 'NeRF (Mildenhall et al., 2020)',
    paperUrl: 'https://arxiv.org/abs/2003.08934',
  ),
  Method(
    id: 'gaussian-splatting',
    name: '3D Gaussian Splatting',
    full: '3D Gaussian Splatting (3B Gauss serpme)',
    level: 'İleri',
    group: '3D & Sahne',
    oneLiner: 'Sahneyi milyonlarca renkli 3D Gauss "bulutçuğu" ile temsil edip gerçek zamanlı işlemek.',
    aliases: ['gaussian splatting', '3dgs', 'splatting', '4d gaussian splatting'],
    intuition: [
      'NeRF yüksek kaliteli ama yavaştır. 3D Gaussian Splatting sahneyi bir sinir ağı yerine açık bir şekilde temsil eder: her biri konum, kovaryans (şekil ve yönelim), opaklık ve görüş açısına bağlı renk (spherical harmonics, küresel harmonikler) parametrelerine sahip milyonlarca 3D Gauss.',
      'İşleme sırasında Gauss\'lar kameraya göre 2D\'ye yansıtılır (splatting, serpme), derinliğe göre sıralanır ve alpha blending (saydamlık karıştırma) ile birleştirilir. Bu GPU rasterleştirmesine çok uygun olduğundan 100+ FPS\'te gerçek zamanlı işleme mümkündür. Eğitim, SfM noktalarından başlar; Gauss\'lar gradient descent ile optimize edilir, gerektiğinde bölünür, klonlanır veya budanır.',
    ],
    steps: [
      'SfM (COLMAP) ile kamera pozlarını ve seyrek nokta bulutunu çıkar.',
      'Her noktaya bir 3D Gauss yerleştir.',
      'Gauss\'ları görüntüye splat et, sırala, alpha blending ile pikselleri hesapla.',
      'Gerçek fotoğrafla fark (L1 + SSIM) üzerinden tüm parametreleri optimize et.',
      'Adaptive density control: az temsil edilen bölgelerde Gauss ekle, gereksizleri buda.',
    ],
    terms: [
      Term('covariance', 'Bir Gauss\'un uzaydaki şeklini ve yönelimini belirleyen matris.', 'kovaryans'),
      Term('alpha blending', 'Yarı saydam katmanları sırasıyla üst üste karıştırma.', 'saydamlık karıştırma'),
      Term('SfM', 'Fotoğraflardan kamera konumlarını ve 3D noktaları çıkaran yöntem (Structure from Motion).', 'hareketten yapı'),
    ],
    related: ['nerf'],
    paper: '3D Gaussian Splatting for Real-Time Radiance Field Rendering (Kerbl et al., 2023)',
    paperUrl: 'https://arxiv.org/abs/2308.04079',
  ),

  // ============================================================ ÖĞRENME PARADİGMALARI
  Method(
    id: 'contrastive',
    name: 'Contrastive Learning',
    full: 'Contrastive Learning (karşıtlık öğrenmesi)',
    level: 'Orta',
    group: 'Öğrenme Paradigmaları',
    oneLiner: 'Etiket olmadan, benzerleri yaklaştırıp farklıları uzaklaştırarak temsil öğrenmek.',
    aliases: ['contrastive', 'self-supervised', 'self-supervised learning', 'simclr', 'moco', 'infonce'],
    intuition: [
      'Etiketlemek pahalıdır. Self-supervised learning (öz-denetimli öğrenme), denetimi verinin kendisinden üretir. Contrastive learning\'de aynı görüntünün iki farklı augmentation\'ı (veri artırma: kırpma, renk değişimi…) bir positive pair (pozitif çift) oluşturur; batch\'teki diğer görüntüler ise negative (negatif) örneklerdir.',
      'Model, pozitif çiftlerin embedding\'lerini birbirine yakın, negatifleri uzak tutmayı öğrenir (InfoNCE loss). Böylece "aynı nesne, farklı görünüm" değişmezliği kazanılır. SimCLR ve MoCo bu fikrin klasik örnekleridir; CLIP aynı mantığı görüntü-metin çiftlerine uygular.',
    ],
    formula: 'L = −log [ exp(sim(zᵢ, zⱼ)/τ) / Σₖ exp(sim(zᵢ, zₖ)/τ) ]',
    formulaNote: 'sim: kosinüs benzerliği, τ: temperature (sıcaklık) parametresi.',
    terms: [
      Term('augmentation', 'Eğitim verisini kırpma, döndürme, renk değişimi gibi dönüşümlerle çeşitlendirme.', 'veri artırma'),
      Term('positive pair', 'Aynı içeriği temsil ettiği bilinen ve birbirine yaklaştırılan örnek çifti.', 'pozitif çift'),
      Term('temperature', 'Softmax dağılımının ne kadar keskin olacağını ayarlayan ölçek.', 'sıcaklık'),
    ],
    related: ['clip', 'dino', 'vit'],
    paper: 'SimCLR (Chen et al., 2020)',
    paperUrl: 'https://arxiv.org/abs/2002.05709',
  ),
  Method(
    id: 'clip',
    name: 'CLIP',
    full: 'Contrastive Language-Image Pre-training',
    level: 'Orta',
    group: 'Öğrenme Paradigmaları',
    oneLiner: 'Görüntü ve metni aynı embedding uzayına yerleştirerek metinle görsel arama ve sınıflandırma.',
    aliases: ['contrastive language-image', 'siglip', 'open_clip', 'vision-language', 'vlm'],
    intuition: [
      'CLIP, internetten toplanan 400 milyon görüntü-alt yazı çiftiyle eğitildi. Bir image encoder (ViT veya ResNet) ve bir text encoder (Transformer), eşleşen görüntü ve metnin embedding\'leri yakın, eşleşmeyenler uzak olacak şekilde contrastive olarak birlikte eğitilir.',
      'Sonuç: ortak bir uzay. Bir görüntüyü sınıflandırmak için "a photo of a {sınıf}" metinlerinin embedding\'leri hesaplanır ve görüntüye en yakın olanı seçilir; hiçbir ek eğitim gerekmez (zero-shot). CLIP; Stable Diffusion\'ın metin koşullamasında, açık sözlüklü (open-vocabulary) tespitte ve VLM\'lerin görüntü encoder\'ı olarak kullanılır. SigLIP, softmax yerine sigmoid loss ile daha verimli bir varyanttır.',
    ],
    formula: 'logits = (I_emb · T_embᵀ) · e^τ\nL = ( CE(logits, etiket) + CE(logitsᵀ, etiket) ) / 2',
    terms: [
      Term('open-vocabulary', 'Sabit bir sınıf listesiyle sınırlı olmadan, metinle tanımlanan herhangi bir sınıfı tanıyabilme.', 'açık sözlüklü'),
      Term('VLM', 'Görüntü ve metni birlikte anlayan model (Vision-Language Model).', 'görüntü-dil modeli'),
    ],
    related: ['contrastive', 'vit', 'diffusion', 'sam'],
    paper: 'Learning Transferable Visual Models From Natural Language Supervision (Radford et al., 2021)',
    paperUrl: 'https://arxiv.org/abs/2103.00020',
  ),
  Method(
    id: 'dino',
    name: 'DINO',
    full: 'DINO / DINOv2 (etiketsiz öz-damıtma)',
    level: 'İleri',
    group: 'Öğrenme Paradigmaları',
    oneLiner: 'Bir öğrenci ağın, kendi hareketli ortalaması olan öğretmeni taklit ederek etiketsiz güçlü öznitelik öğrenmesi.',
    aliases: ['dinov2', 'dinov3', 'self-distillation'],
    intuition: [
      'DINO, negatif örnek kullanmayan bir self-supervised yöntemdir. Aynı görüntünün farklı kırpımları iki ağa verilir: student (öğrenci) küçük yerel kırpımları, teacher (öğretmen) ise büyük global kırpımları görür. Öğrenci, öğretmenin çıktı dağılımını taklit etmeye çalışır.',
      'Öğretmen ayrıca eğitilmez; öğrencinin ağırlıklarının EMA\'sıdır (üstel hareketli ortalama). Çöküşü (her şeye aynı çıktıyı vermeyi) önlemek için centering ve sharpening uygulanır. Sonuçta ViT\'in attention haritaları, hiç etiket görmeden nesneleri kendiliğinden segmente eder. DINOv2, çok büyük ve özenle seçilmiş veriyle eğitilerek derinlik tahmini, segmentasyon ve retrieval için hazır kullanılabilen genel amaçlı öznitelikler sunar.',
    ],
    terms: [
      Term('EMA', 'Ağırlıkların zaman içinde yumuşatılmış ortalaması (Exponential Moving Average).', 'üstel hareketli ortalama'),
      Term('teacher-student', 'Bir ağın (öğrenci) diğerinin (öğretmen) çıktılarını taklit ederek öğrendiği düzen.', 'öğretmen-öğrenci'),
    ],
    related: ['vit', 'contrastive', 'distillation'],
    paper: 'Emerging Properties in Self-Supervised Vision Transformers (Caron et al., 2021)',
    paperUrl: 'https://arxiv.org/abs/2104.14294',
  ),
  Method(
    id: 'rl',
    name: 'Reinforcement Learning',
    full: 'Reinforcement Learning (pekiştirmeli öğrenme) & RLHF',
    level: 'Orta',
    group: 'Öğrenme Paradigmaları',
    oneLiner: 'Bir ajanın deneme-yanılmayla ödülü en çoklayan davranışı öğrenmesi.',
    aliases: ['reinforcement learning', 'rlhf', 'ppo', 'grpo', 'dpo', 'reward model', 'policy gradient'],
    intuition: [
      'Reinforcement learning (pekiştirmeli öğrenme) etiketli doğru cevaplar yerine bir reward (ödül) sinyaliyle öğrenir. Ajan bir policy\'ye (politika) göre eylem seçer, ortamdan ödül alır ve gelecekteki toplam ödülü artıracak şekilde politikasını günceller. Robotik ve oyunlarda klasik kullanım alanıdır.',
      'LLM ve VLM\'lerde RLHF (insan geri bildirimiyle pekiştirmeli öğrenme) kullanılır: insanların tercihleriyle bir reward model eğitilir, ana model PPO gibi bir algoritmayla bu ödülü artıracak şekilde ince ayarlanır. GRPO, ayrı bir değer ağı yerine aynı soruya verilen bir grup cevabı birbirine göre değerlendirerek reasoning (akıl yürütme) modellerinin eğitiminde yaygınlaştı; DPO ise tercihleri doğrudan bir loss\'a çevirerek RL döngüsünü atlar.',
    ],
    terms: [
      Term('policy', 'Ajanın bir durumda hangi eylemi seçeceğini belirleyen fonksiyon.', 'politika'),
      Term('reward', 'Bir eylemin ne kadar iyi olduğunu belirten sayısal geri bildirim.', 'ödül'),
      Term('RLHF', 'İnsan tercihleriyle eğitilmiş bir ödül modeli kullanarak modeli ince ayarlama.', 'insan geri bildirimiyle pekiştirmeli öğrenme'),
    ],
    related: ['distillation', 'lora'],
    paper: 'Training language models to follow instructions with human feedback (Ouyang et al., 2022)',
    paperUrl: 'https://arxiv.org/abs/2203.02155',
  ),

  // ============================================================ VERİMLİLİK
  Method(
    id: 'distillation',
    name: 'Knowledge Distillation',
    full: 'Knowledge Distillation (bilgi damıtma)',
    level: 'Orta',
    group: 'Verimlilik',
    oneLiner: 'Büyük bir öğretmen modelin bilgisini küçük, hızlı bir öğrenci modele aktarmak.',
    aliases: ['distillation', 'knowledge distillation', 'distill', 'soft labels', 'teacher model'],
    intuition: [
      'Büyük modeller doğrudur ama cihazda çalıştırmak için ağırdır. Knowledge distillation (bilgi damıtma), küçük bir student modeli sadece doğru etiketlerle değil, büyük teacher modelin olasılık dağılımlarıyla (soft labels, yumuşak etiketler) eğitir.',
      'Soft label\'lar "dark knowledge" (karanlık bilgi) taşır: öğretmen bir kedi resmine %90 kedi, %8 kaplan, %0.1 araba diyorsa, kedinin kaplana arabadan daha çok benzediğini de öğretir. Temperature ile dağılım yumuşatılarak bu bilgi belirginleştirilir. Bugün diffusion modellerini birkaç adıma indirmek (consistency/adversarial distillation) ve küçük LLM\'ler eğitmek için de yaygın kullanılır.',
    ],
    formula: 'L = α · CE(y, p_s) + (1 − α) · τ² · KL( p_t^τ ‖ p_s^τ )',
    formulaNote: 'p^τ = softmax(z/τ): temperature ile yumuşatılmış olasılıklar.',
    terms: [
      Term('soft labels', 'Tek doğru sınıf yerine tüm sınıflara olasılık dağıtan etiketler.', 'yumuşak etiketler'),
      Term('student model', 'Öğretmenden bilgi aktarılarak eğitilen küçük model.', 'öğrenci model'),
    ],
    related: ['quantization', 'dino', 'lora'],
    paper: 'Distilling the Knowledge in a Neural Network (Hinton et al., 2015)',
    paperUrl: 'https://arxiv.org/abs/1503.02531',
  ),
  Method(
    id: 'quantization',
    name: 'Quantization',
    full: 'Quantization (nicemleme)',
    level: 'Orta',
    group: 'Verimlilik',
    oneLiner: 'Ağırlıkları ve aktivasyonları daha az bitle temsil ederek modeli küçültüp hızlandırmak.',
    aliases: ['quantization', 'int8', 'int4', 'fp8', 'ptq', 'qat', 'quantized'],
    intuition: [
      'Modeller genelde 32 veya 16 bitlik ondalık sayılarla eğitilir. Quantization (nicemleme), bu değerleri INT8, INT4 hatta daha düşük bitli tam sayılara eşler. Bellek 4-8 kat azalır, tam sayı aritmetiği daha hızlı ve enerji verimlidir; bu da modeli telefonda veya edge cihazda çalıştırmayı mümkün kılar.',
      'Bedeli, rounding (yuvarlama) hatasıdır. Her tensör için bir scale (ölçek) ve zero-point (sıfır noktası) seçilir; aykırı değerler (outlier) ölçeği büyütüp hassasiyeti düşürdüğü için kanal başına veya grup başına ölçekleme kullanılır. PTQ (eğitim sonrası nicemleme) hızlıdır; QAT (nicemleme farkındalıklı eğitim) ise nicemlemeyi eğitimde simüle ederek kaybı en aza indirir.',
    ],
    formula: 'q = round( x / s ) + z        x̂ = s · (q − z)',
    formulaNote: 's: scale, z: zero-point. b bit ile 2ᵇ seviye temsil edilir.',
    terms: [
      Term('scale', 'Ondalık değerleri tam sayı aralığına eşleyen çarpan.', 'ölçek'),
      Term('PTQ', 'Eğitimi bitmiş modeli küçük bir kalibrasyon verisiyle nicemleme (Post-Training Quantization).', 'eğitim sonrası nicemleme'),
      Term('QAT', 'Nicemleme etkisini eğitim sırasında simüle eden yöntem (Quantization-Aware Training).', 'nicemleme farkındalıklı eğitim'),
      Term('edge device', 'Bulut yerine verinin üretildiği yerde çalışan cihaz (telefon, kamera, gömülü kart).', 'uç cihaz'),
    ],
    related: ['distillation', 'lora'],
    paper: 'Quantization and Training of Neural Networks for Efficient Integer-Arithmetic-Only Inference (Jacob et al., 2017)',
    paperUrl: 'https://arxiv.org/abs/1712.05877',
  ),
  Method(
    id: 'lora',
    name: 'LoRA',
    full: 'Low-Rank Adaptation (düşük ranklı uyarlama)',
    level: 'Orta',
    group: 'Verimlilik',
    oneLiner: 'Dev bir modeli, ağırlıklarına sadece küçük düşük ranklı matrisler ekleyerek ince ayarlamak.',
    aliases: ['low-rank adaptation', 'qlora', 'peft', 'adapter', 'parameter-efficient fine-tuning'],
    intuition: [
      'Milyarlarca parametreli bir modeli tamamen fine-tune etmek (ince ayar) çok bellek ister. LoRA\'nın gözlemi: ince ayar sırasında ağırlıklardaki değişim ΔW aslında düşük ranklıdır, yani çok daha az boyutla ifade edilebilir.',
      'Bu yüzden orijinal W dondurulur ve yanına iki küçük matris eklenir: ΔW = B·A (A: r×d, B: d×r, r ≪ d, ör. r=8). Sadece A ve B eğitilir; eğitilen parametre sayısı %0.1\'in altına düşebilir. Eğitimden sonra B·A, W\'ye eklenerek inference\'ta ek maliyet sıfırlanır. Stable Diffusion\'da stil/karakter LoRA\'ları ve QLoRA (4-bit nicemlenmiş model + LoRA) bu sayede yaygınlaştı.',
    ],
    formula: 'h = W₀x + ΔWx = W₀x + (α/r) · B·A·x',
    terms: [
      Term('fine-tuning', 'Önceden eğitilmiş bir modeli yeni bir görev veya veriyle ek eğitimden geçirme.', 'ince ayar'),
      Term('rank', 'Bir matrisin doğrusal bağımsız satır/sütun sayısı; bilgi kapasitesinin ölçüsü.', 'rank / mertebe'),
    ],
    related: ['quantization', 'distillation', 'attention'],
    paper: 'LoRA: Low-Rank Adaptation of Large Language Models (Hu et al., 2021)',
    paperUrl: 'https://arxiv.org/abs/2106.09685',
  ),
  Method(
    id: 'moe',
    name: 'Mixture of Experts',
    full: 'Mixture of Experts (uzmanlar karışımı)',
    level: 'İleri',
    group: 'Verimlilik',
    oneLiner: 'Her token için çok sayıda uzman ağdan sadece birkaçını çalıştırarak kapasiteyi ucuza büyütmek.',
    aliases: ['moe', 'mixture-of-experts', 'sparse moe', 'router', 'gating'],
    intuition: [
      'Bir modeli büyütmek genelde hesaplamayı da büyütür. Mixture of Experts (uzmanlar karışımı), Transformer\'daki tek MLP katmanını çok sayıda paralel expert (uzman) MLP ile değiştirir. Bir router (yönlendirici) ağı her token için en uygun k uzmanı (ör. top-2) seçer; sadece onlar çalışır.',
      'Böylece toplam parametre sayısı çok büyük (yüz milyarlarca) olsa da token başına aktif parametre küçük kalır: büyük modelin bilgisi, küçük modelin hızında. Zorluk, yükü dengelemektir; bazı uzmanların hiç kullanılmaması veya aşırı yüklenmesi için load balancing loss (yük dengeleme kaybı) eklenir. Mixtral, DeepSeek ve birçok güncel büyük model MoE kullanır.',
    ],
    formula: 'y = Σ_{i ∈ TopK(g(x))} g_i(x) · E_i(x)',
    formulaNote: 'g: router\'ın softmax çıktısı, E_i: i. uzman.',
    terms: [
      Term('expert', 'MoE katmanındaki paralel alt ağlardan her biri.', 'uzman'),
      Term('router', 'Her token\'ı hangi uzmanlara göndereceğine karar veren küçük ağ.', 'yönlendirici'),
      Term('sparse', 'Hesaplamanın sadece küçük bir alt kümede yapıldığı yapı.', 'seyrek'),
    ],
    related: ['attention', 'lora'],
    paper: 'Outrageously Large Neural Networks: The Sparsely-Gated MoE Layer (Shazeer et al., 2017)',
    paperUrl: 'https://arxiv.org/abs/1701.06538',
  ),
];
