# TextDatabase::Session の導入と Player の作り方の統一 タスクリスト

## 目的

- 複数のファイルを読み書きする処理の読み込みと書き込みを `Kasetsu::Infrastructure::TextDatabase::Session` に集め, 書き込みを `commit` の1か所にする
  - 保存漏れ, 途中で die したときの中途半端な書き込み, 同じ行が別オブジェクトになることによる上書きを防ぐ
  - 最初の利用者はプレイヤーのターンの実行(`PlayersTurnProcessor`)だが, 画面側の処理など他のユースケースでも使える汎用の仕組みにする
- コマンドが参照できる Player の関連データを, コマンドごとに宣言したクラスで限定し, 作り方を1通りにそろえる

## 方針(決定事項)

### 仕組みと使い方の分担

- 仕組み(TextDatabase 側): `Kasetsu::Infrastructure::TextDatabase::Session`
  - ゲームのルールを知らない. 読み込んだ行を同じオブジェクトとして返し, 変更をためて `commit` で書く
- 使い方(UseCase 側): どの範囲でセッションを作り, いつ `commit` し, 失敗したらどうするか
  - プレイヤーのターンの実行では, 1人の1ターンごとにセッションを作る

### Session の API

- データベースから作る: `$db->new_session`
- コレクション名で指定する
  - 読み込み: `fetch_row(name)` / `fetch_row(name => $id)`(Directory) / `fetch_all_rows(name)` / `fetch_row_by_index(name => $index)`
  - 書き込みの登録: `store_row(name => $dto)` / `store_row(name => $id, $dto)`(Directory) / `store_all_rows(name => \@rows)` / `append_rows(name => \@rows)` / `append_rows(name => $id, \@rows)`(Directory)
  - `commit`
- 何を書くかは知らない汎用の入れ物にする. 扱うコレクションが増えても Session は変更しない
- 引数のファイルの型は具象クラス(`InstanceOf[MultipleRowsFile]` など)で検査する
- 行を特定するキーはファイルの `path`(MultipleRowsFile は `path` + 行の index)
- 同じキーに別オブジェクトを登録したら die する
- `commit` は状態のファイルを先に, ログを後に書く
- 書き換えないマスタ類(`soldiers`, `commands`, `weapons`, `books`)は Session を通さず直接読んでよい

### Player

- Player は executor(`CommandExecutor->execute`)で作る
  - 各コマンドの create_player($dto, $session) を使う 土台では `CommandExecutor::Player`
  - 各コマンド側で必要があれば Player のクラスを作り, create_player をオーバーライド
- 能力値の経験値は Player インスタンスが持つため, executor が作った1つのインスタンスを最後まで使う
- 土台の Player は `WithTownRole` を必ず持つ(`Command::Role` の自国チェックで使うため)
- DTO のフィールドは能力値以外は絞らない

## タスク

### 0. 事前準備

- [ ] `t/use_case/game/players_turn_processor/process.t` に, 今の挙動を固定するテストを追加する
  - [ ] `CommandExecutor->execute` のモックの中でプレイヤーを変更し, その変更が保存されること
  - [ ] 兵数が米より多いとき, 米と兵が 0 で保存され, 【脱走】のログが残ること
- [ ] `File/Encoder.pm` のエスケープを直す(Session の commit で書くデータが壊れないようにするため)
  - [ ] `_to_html_special_characters` の `ord($_) - 16` を `ord($_)` にする
  - [ ] 改行を含む値の扱いを決める(エスケープするか, die するか)
  - [ ] `json_column` の値に区切り文字が含まれる場合の扱いを決める

### 1. TextDatabase の準備

- [ ] `Database` に `new_session` を追加する
- [ ] MultipleRowsFile の `delete_row_by_index` の扱いを決める(行番号がずれ, Session が持つ DTO の index が古くなるため)
  - 案: 削除は `store_all_rows` による全体の置き換えだけにする

### 2. Session の作成

- [ ] `lib/Kasetsu/Infrastructure/TextDatabase/Session.pm` を作成する
  - [ ] 読み込み
    - 同じ `path` は2回目以降キャッシュを返す
    - ファイルが存在しない場合 `fetch_row` は undef
  - [ ] 書き込みの登録
    - `store_all_rows` は読み込みのキャッシュも差し替える
    - 同じキーに別オブジェクト → die
    - 同じファイルに全置換と行単位の更新が混在 → die
  - [ ] `commit`
    - 状態をすべて書いてから, ログを書く(途中で落ちた場合に「ログはあるのに状態が変わっていない」を防ぐ)
    - 状態のファイル同士の順番は正しさに影響しない. 毎回同じ動作にするため, キー(path)の昇順で書く
    - 同じログファイルに登録された行は, 登録順を保つ
    - MultipleRowsFile の複数行の更新は, 1回の読み込みと書き込みにまとめる
    - ログは1ファイルにつき1回の `append_rows` にまとめる(古い順に渡す)
    - `commit` 後に同じセッションを使ったら die する(使い回しを防ぐ)
  - [ ] POD に「読み込んだデータを同じオブジェクトとして持ち, commit でまとめて書く. 本当のトランザクションではない」と書く
- [ ] `t/infrastructure/text_database/session/` にテストを追加する
  - [ ] 同じ行を2回読むと同じオブジェクトが返る
  - [ ] `commit` するまでファイルは変わらない
  - [ ] 二重登録, 全置換と行単位の混在で die する
  - [ ] `store_all_rows` 後の `fetch_all_rows` が新しい配列を返す
  - [ ] ログが古い順に追記される(ファイル上は新しいものが先頭)
  - [ ] Directory のファイルを id で読み書きできる

### 3. ログの書き込みを Session 経由にする

- [ ] `PlayerLogger` に `session` を持たせ, `log` を `append_rows(player_logs => $id, ...)` の登録に変える
  - `DefenderLogger` は継承しているので変更不要か確認する
- [ ] `Core::Logger` の `log_game` / `log_game_summary` を, Session に登録するロガー(例: `GameLogger`)に置き換える
  - [ ] `JoinCountry` と `Battle` の呼び出しを置き換える
  - [ ] `PlayersTurnProcessor` の放置削除のゲームログの扱いを決める(削除は commit しないため)
- [ ] `PlayersTurnProcessor` の `player_turn_logs` への追記を Session 経由にする

### 4. CommandExecutor を Session 経由にする

- [ ] `execute` の引数に session を追加する
- [ ] `_shift_player_command` の読み込みと書き込みを Session 経由にする
- [ ] 実行したプレイヤーの DTO を, 実行後に必ず `store_row(players => ...)` で登録する
- [ ] 都市の読み込みを `fetch_all_rows('towns')` にする

### 5. コマンドの読み書きを Session 経由にする

- [ ] `Command::Role` に `session` を持たせる
- [ ] `store` フックを `register_changes` にリネームし, ファイルへの書き込みを Session への登録に変える
  - [ ] AssembleUnit
  - [ ] Battle
  - [ ] Conscript
  - [ ] DefendTown
  - [ ] DevelopBusiness
  - [ ] DevelopFarm
  - [ ] DevelopTechnology
  - [ ] DistributeRice
  - [ ] RecruitPlayer
  - [ ] ReinforceWall
  - [ ] ReinforceWallDurability
- [ ] lazy builder の読み込みを `session->fetch_*` に変える(マスタ類は除く)
  - [ ] AssembleUnit(隊員のプレイヤー)
  - [ ] Battle(towns, countries, town_defenders, 守備側のプレイヤー)
  - [ ] DefendTown(town_defenders)
  - [ ] JoinCountry(countries, blacklist)
  - [ ] Move(countries, 移動先の都市)
- [ ] 不要になった `*_file` 属性(towns_file, countries_file など)を削除する
- [ ] 各コマンドのテストを, Session に登録された内容または commit 後のファイルで確認する形に直す

### 6. Player の作り方をそろえる

- [ ] 土台の `CommandExecutor::Player`
  - [ ] `session` を持たせる
  - [ ] `WithWeaponRole` / `WithBookRole` を外し, `WithTownRole` だけにする
  - [ ] `with` をクラスの最後に移し, 不要になった `BEGIN` を外す
- [ ] ロールが関連データを Session から取るようにする(`towns` / `countries` の required 引数をなくす)
  - [ ] `WithTownRole`
  - [ ] `WithCountryRole`
- [ ] `Command::Role` に `create_player`(既定は土台)を追加
- [ ] `CommandExecutor->execute` で `$command_class->create_player(dto => ..., session => ...)` を使い, 同じインスタンスで `apply_growth_abilities` する
- [ ] コマンドごとの Player クラスを作り, `create_player` で返す
  - [ ] 書物(`WithBookRole`): BuyBook, DevelopBusiness, DevelopFarm, DevelopTechnology, ReinforceWall, ReinforceWallDurability
  - [ ] 武器(`WithWeaponRole`): BuyWeapon
  - [ ] 国(`WithCountryRole`): Move, JoinCountry
  - [ ] 戦闘(`WithWeaponRole` + `WithCountryRole`): Battle
- [ ] `CommandExecutor::PlayerWithCountry` を削除し, Move / JoinCountry は `$self->player->has_country` を使う
- [ ] `Battle::Attacker` から `WithCountryRole` を外し, 包んでいる Battle 用の Player に委譲する
- [ ] CommandExecutor::Player で各能力値にアクセスしてしまったり値を直接セットしてしまわないよう, dto から委譲しないようにする
- [ ] テストで Player を作っている箇所を, コマンドごとの Player クラスと Session を使う形に直す

### 7. PlayersTurnProcessor を Session 経由にする

- [ ] プレイヤーごとに `$db->new_session` でセッションを作り, プレイヤーを `fetch_row(players => $id)` で読む
- [ ] 給料・昇格(`SalaryReceiver` / `RankUpService`)の都市の読み込みと, ログを Session 経由にする
- [ ] コマンド実行前の `store_row`(command_execute_at を進める保存)をなくし, 最後の `commit` だけにする
- [ ] プレイヤーごとに try/catch し, 失敗したら
  - セッションは commit しない
  - ディスクから読み直したプレイヤーの `command_execute_at` だけ進めて保存する
  - エラーを記録して次のプレイヤーに進む
- [ ] 0 で追加したテストが通ることを確認する

## 対象外(別の作業として行う)
- `MonthProcessor` にロックがない問題と, 「ターンの処理 → 月の処理」の順番を1つのロックの中で保証するユースケースの作成
- `TextDatabase->database` のシングルトンをやめ, ルートディレクトリを渡してデータベースを作れるようにすること

## want?
- `commit` の書き込み中にプロセスが落ちた場合の対策(テキストファイルのため本当のトランザクションは作れない)
- 「読む → 変更する → 書く」をロックの中で行う仕組み(別のプロセスと同時に書いた場合の変更の消失への対策)
- PerlFileDatabase と TextDatabase の DSL の共通化
- TextDatabase の Collection の構造の整理(Factory の削除, ファイルの種類ごとの操作のロール化)

