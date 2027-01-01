use v5.36;
use Test::More;
use File::Temp qw(tempfile);
use Transform qw(db2dsc dsc2table);

sub parse_db( $text ) {
	my ( $fh, $path ) = tempfile( UNLINK => 1 );
	print {$fh} $text;
	close $fh or die $!;
	return db2dsc($path);
}

my @warnings;
local $SIG{__WARN__} = sub { push @warnings, @_ };
eval { parse_db("Game\tTest Game\nTypoField\tbad\n") };
like $@, qr/^unrecognized entry: TypoField/, 'reject an unknown field';

my $rows = parse_db("\n \t\nGame\tZulu\nId\t2\n\n\n# separator\n\nGame\tAlpha\nId\t1\n\n\n");
is_deeply $rows, [ { Game => 'Alpha', Id => '1' }, { Game => 'Zulu', Id => '2' } ],
	'only games become records';
my @table = dsc2table($rows);
is_deeply $table[0], [qw(Game Id)], 'the first game supplies the header';
is_deeply parse_db(''), [], 'empty database';
is_deeply parse_db("\n# note\n\n\t\n"), [], 'whitespace and comments only';
is_deeply parse_db("Game\tZulu\nId\t2\nGenre\tZeta,Alpha\nHints\nYear\t2000\n"), [
	{ Game => 'Zulu', Id => '2', Genre => ['Alpha', 'Zeta'], Hints => '',
	  Year => '2000-01-01T00:00:00.000Z' }
], 'convert a game with no final separator';
is_deeply parse_db("Game\tTest\n\n"), [ { Game => 'Test' } ], 'trailing separator';
is_deeply \@warnings, [], 'no parser warnings';

done_testing;
