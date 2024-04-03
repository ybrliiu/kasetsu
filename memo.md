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

# 次やること(検討中)
- Infrastructure::PerlFileDataBase を実装する
  - 次のようなDSLでデータ定義してDTO classに紐付けるようにする
    - TextDataBase のDSLに寄せる
    - columnでなくattributeなのは列(column)とは言えないと思ったから
```
file 'soldiers' => collection {
  path '';
  record {
    dto_class 'Kasetsu::Infrastructure::PerlFileDataBase::Soldier';
    attribute id => Int;
    column name => Str;
    nested_column hoge => record {
      dto_class 'Kasetsu::Infrastructure::PerlFileDataBase::Soldier::AbilytyValue';
      column force      => Int;
      column intellect  => Int;
      column leadership => Int;
    };
  };
};

my $solders = PerlFileDataBase->database->get_config('soldiers');
```
- 思ったけどDTOの配列からめあてのもの探すの大変だなあ
  - 毎回検索のための似た処理書くのも微妙だし
  - まとめるクラスが必要そう, hash index もほしい
- そもそも- Infrastructure::TextDataBase::PerlFile 作ろうとしたのってマスタデータと同じように扱えるようにしたかったからだった
- Infrastructure::MasterData 的な名前にしてデータ操作もできるようにするか！
