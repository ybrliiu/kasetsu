# TODO
- ロードマップを作成する
- 機能実装
  - コマンド実行系
  - ログイン, ユーザ登録
- テンプレートエンジンは xslate

# リファクタリングしたいところ
- TextDataBaseのエラー処理の見直し
  - エラーのときはきちんと例外を投げる
  - システムコール系の関数など例外を投げるべきところはきちんと例外をなげる
  - Declare で発生するエラーをわかりやすくしたい
- decoder, encoder で使っているテストクラスをまとめる?

# ops関連でやりたいこと
- perl::critic 導入
- perltidy 導入
- CI回してテストとデプロイ自動化させたい
- github関連の通知来るようにしたい
  - 組織アカウント運用するのが良さそう?

# 次やること
- generics テスト書く(facotoryのテストは消す)
- Infrastructure::Config::PerlFile 消す
- Infrastructure::TextDataBase::PerlFile 実装
  - Record の型制約は generics で作る
  - Column のクラス関係の再構成
    - NestedColumnRole 廃止
    - NestedColumn は PerlFile 用に
    - 元 NestedColumn は NestedTextColumn に？
    - 受け付けるattribute の型は union 型で表現

# 次やること(検討中)
- generics は alternative type だけ残してあとはgithubにあげてるやつに差し替える
- Infrastructure::TextDataBase::PerlFile の実装やそれに伴う変更は巻き戻す
  - perlのデータ構造で保存できるようにしたいのもわかるけどtextdatabseと一緒くたにするのは混ぜるな危険感がすごい
- Infrastructure::Config::PerlFile を実装する
  - 次のようなDSLでデータ定義してDTO classに紐付けるようにする
    - TextDataBase のDSLに寄せる
    - columnでなくattributeなのは列(column)とは言えないと思ったから
  - ロード時に型定義参照してチェックしてもいいかもしれない
```
config 'soldiers' => collection {
  path '';
  record {
    dto_class 'Kasetsu::Infrastructure::DTO::Soldier';
    attribute id   => Int;
    attribute name => Str;
    nested_attribute hoge => record {
      dto_class '';
      attribute force      => Int;
      attribute intellect  => Int;
      attribute leadership => Int;
    };
  };
};

my $solders = ConfigDatabase->database->get_config('soldiers');
```
- DTOの名前空間はTextDataBaseもKasetsu::Infrastructure::DTO::にしていいかもしれん
- 思ったけどDTOの配列からめあてのもの探すの大変だなあ
  - 毎回検索のための似た処理書くのも微妙だし
  - まとめるクラスが必要そう, hash index もほしい
- そもそも- Infrastructure::TextDataBase::PerlFile 作ろうとしたのってマスタデータと同じように扱えるようにしたかったからだった
- Infrastructure::MasterData 的な名前にしてデータ操作もできるようにするか！
