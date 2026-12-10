package Kasetsu::Infrastructure::PerlFileDatabase::Declare;
use Kasetsu::Base;
no feature 'signatures';
use Exporter qw( import );

use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Database';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::File';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Record' => 'Record', 'RecordType';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Columns';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Column';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::NestedColumn';
use Kasetsu::Infrastructure::PerlFileDatabase::MetaDTOClassCreator qw( create_meta_dto_class );
use Hash::Util qw( lock_ref_keys );
use File::Spec;
use Class::Load qw( is_class_loaded );
use Kasetsu::Home qw( detect_home_dir );
use Kasetsu::Type::Utils qw( TypeConstraintType MaybeClassName );

{
  my @class_methods = qw( database );

  my @dsls = qw(
    file
    name
    path
    record
    dto_class
    attribute
    column
    nested_column
  );

  our @EXPORT = (@class_methods, @dsls);
}

sub database {
  state $c = compile(ClassName);
  my $class = $c->(@_);
  state %database_of;
  $database_of{$class} //= Database->new;
}

{
  my %Building_data;

  sub file(&) {
    state $c = compile(CodeRef);
    my ($code) = $c->(@_);

    local $Building_data{name} = undef;
    local $Building_data{file_params} = lock_ref_keys({
      path   => undef,
      record => undef,
    });

    $code->();

    my $file = File->new($Building_data{file_params});

    my $klass = caller;
    $klass->database->add_file($Building_data{name} => $file);
  }

  sub name($) {
    state $c = compile(Str);
    my ($name) = $c->(@_);
    $Building_data{name} = $name;
  }

  sub path($) {
    state $c = compile(Str);
    my ($path) = $c->(@_);

    # script ディレクトリ以下で起動したcgiから使う場合と
    # プロジェクトルートから起動した場合の差異を埋めるため
    # 絶対パス指定にする
    my $abs_path = File::Spec->catfile(detect_home_dir(), $path);
    $Building_data{file_params}{path} = $abs_path;
  }

  sub record(&) {
    state $c = compile(CodeRef);
    my ($code) = $c->(@_);

    local $Building_data{record_params} = lock_ref_keys({
      dto_class        => undef,
      attributes       => [],
      columns_contents => [],
    });
    
    $code->();

    my ($dto_class, $attributes, $columns_contents) =
      $Building_data{record_params}->@{qw( dto_class attributes columns_contents )};
    unless ( is_class_loaded($dto_class) ) {
      my @attributes_params = (
        @$attributes,
        map {
          +{
            name => $_->name,
            isa  => $_->type_constraint,
          }
        } @$columns_contents,
      );
      create_meta_dto_class($dto_class, \@attributes_params);
    }

    $Building_data{file_params}{record} = Record->new(
      dto_class => $dto_class,
      columns   => Columns->new(contents => $columns_contents),
    );
  }

  sub dto_class($) {
    state $c = compile(MaybeClassName);
    my ($dto_class) = $c->(@_);
    $Building_data{record_params}{dto_class} = $dto_class;
  }

  sub attribute($$) {
    state $c = compile(Str, TypeConstraintType);
    my ($name, $type_constraint) = $c->(@_);
    push $Building_data{record_params}{attributes}->@*, +{
      name => $name,
      isa  => $type_constraint,
    };
  }

  sub column($$) {
    state $c = compile(Str, TypeConstraintType);
    my ($name, $type_constraint) = $c->(@_);
    push $Building_data{record_params}{columns_contents}->@*, Column->new(
      name             => $name,
      type_constraint  => $type_constraint,
    );
  }

  sub nested_column($$) {
    state $c = compile(Str, RecordType);
    my ($name, $record) = $c->(@_);
    push $Building_data{record_params}{columns_contents}->@*, NestedColumn->new(
      name             => $name,
      record           => $record,
      type_constraint  => RecordType,
    );
  }
}

1;
