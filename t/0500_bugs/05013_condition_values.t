use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use Template::Liquid;

# A condition looked each side up, then looked the value up again as if it
# were Liquid: a variable holding "b" compared as the variable b, and one
# holding "(1..n)" built a range. A value is data.
sub render {
    my ($src, %vars) = @_;
    local $SIG{__WARN__} = sub { };
    return Template::Liquid->parse("{% if $src %}T{% else %}F{% endif %}")
        ->render(%vars);
}
is render('a == b', a => 'b', b => 0), 'F',
    'a value naming a variable is not that variable';
is render('v == w', v => '(1..3)', w => [1, 2, 3]), 'F',
    'a value that looks like a range is not a range';
is render('v contains "x"', v => 'aQb', x => 'Q'), 'F',
    'a quoted literal is not looked up as a variable';
is render('v', v => 'false'), 'T', 'the string "false" is true, as in Ruby';
is render('n == 0',          n => 0),  'T', 'zero still compares';
is render('s == ""',         s => ''), 'T', 'and the empty string';
is render('n',               n => 0),  'F', 'and zero is still false';
is render('m == 1',          m => 1),  'T', 'a plain comparison is unchanged';
is render('m > 0 and m < 2', m => 1),  'T', 'and a compound one';
done_testing;
