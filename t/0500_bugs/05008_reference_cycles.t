use strict;
use warnings;
use Test::More;
use Scalar::Util qw[weaken isweak refaddr reftype];
use lib          qw[../../lib ../../blib/lib];
use Template::Liquid;

# Every node links to its template, and tags and blocks to their parent. The
# template owns the tree, so those links must be weak, or each parse is a
# reference cycle Perl never frees.
{

    package Template::LiquidX::Tag::Strong;
    use base 'Template::Liquid::Tag';
    Template::Liquid::register_tag('strong');

    # As a tag written outside this dist would: both links stored as given.
    sub new {
        my ($class, $args) = @_;
        return
            bless {name     => 'strong',
                   tag_name => $args->{tag_name},
                   markup   => $args->{markup},
                   parent   => $args->{parent},
                   template => $args->{template}
            }, $class;
    }
    sub render { ref $_[0]->{parent} }
}
my $src
    = '{% if x > 1 %}big{% else %}small{% endif %}'
    . '{% case y %}{% when "a" %}A{% when "b", "c" %}BC{% else %}Z{% endcase %}'
    . '{% for i in list %}{{ i }}{% unless i == 2 %},{% endunless %}{% endfor %}'
    . '{% capture c %}x{% endcapture %}{{ c | upcase }}';
{
    my $template = Template::Liquid->parse($src);
    is $template->render(x => 2, y => 'b', list => [1, 2, 3]),
        'bigBC1,23,X', 'renders';
    my %weak = (template => $template,
                document => $template->{document},
                context  => $template->{context},
    );
    weaken $weak{$_} for keys %weak;
    undef $template;
    ok !defined $weak{$_}, "the $_ is freed with the template"
        for sort keys %weak;
}
{
    my $object = {name => 'Harborside'};
    my $weak   = $object;
    weaken $weak;
    is +Template::Liquid->parse('{{ o.name }}')->render(o => $object),
        'Harborside', 'renders a variable';
    undef $object;
    ok !defined $weak, 'and a variable passed to render is freed';
}
for my $broken ('{% for %}', '{% case x %}{% when %}a{% endcase %}') {
    my $template = Template::Liquid->new;
    my $weak     = $template;
    weaken $weak;
    ok !eval { $template->parse($broken); 1 }, "$broken does not parse";
    undef $template;
    ok !defined $weak, 'and its template is freed';
}
{
    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, @_ };
    my $template = Template::Liquid->new;
    $template->parse('{% if x %}a{% endif %}');
    $template->parse('{% if x %}b{% endif %}');
    is $template->render(x => 1), 'ab', 'a template parsed twice renders';
    is_deeply \@warnings, [], 'without a warning';
}
{
    my $template = Template::Liquid->parse('{% strong %}');
    is $template->render(), 'Template::Liquid::Document',
        'a tag that stored its links as given still has its parent';
    my $weak = $template;
    weaken $weak;
    undef $template;
    ok !defined $weak, 'and does not keep its template alive';
}
{
    my $template = Template::Liquid->parse('{{ a }}{% if a %}B{% endif %}');
    $template->{context}
        = Template::Liquid::Context->new(template => $template,
                                         assigns  => {a => 'A'});
    is $template->render(), 'AB', 'renders with a context made by the caller';
    my $weak = $template;
    weaken $weak;
    undef $template;
    ok !defined $weak, 'which does not keep its template alive';
}
{
    # The property behind all of the above, checked directly: a parsed tree
    # is a tree. The only link from a node back up it is `template`, held
    # weakly. Any other link to an ancestor is a reference cycle, and a
    # back-reference into the middle of the tree, which Storable before 3.16
    # resolves to the wrong object once it has stored a tag's regexp.
    my $template
        = Template::Liquid->parse(
              '{% assign a = 1 %}{% capture c %}x{% endcapture %}'
            . '{% if a > 1 %}A{% elsif a %}B{% else %}C{% endif %}'
            . '{% unless a %}D{% endunless %}'
            . '{% case a %}{% when 1, 2 %}E{% else %}F{% endcase %}'
            . '{% for i in list %}{% if i == 2 %}{% continue %}{% endif %}'
            . '{{ i | plus: 1 }}{% cycle g: "x", "y" %}{% if i == 3 %}{% break %}'
            . '{% endif %}{% else %}G{% endfor %}{% cycle g: "x", "y" %}'
            . '{% increment n %}{% decrement n %}{% raw %}{{ r }}{% endraw %}'
            . '{% comment %}H{% endcomment %}');
    is $template->render(list => [1, 2, 3]), 'BE2x4yx01{{ r }}',
        'a template using every tag renders';
    my @upward;
    upward_links($template, 'template', {}, \@upward);
    is_deeply \@upward, [],
        'and no node links back up the tree, but weakly to the template';

    sub upward_links {
        my ($node, $where, $on_path, $found) = @_;
        my $type = reftype($node) // return;
        my @slots
            = $type eq 'HASH'  ? map { [$_, \$node->{$_}] } sort keys %$node
            : $type eq 'ARRAY' ? map { ["[$_]", \$node->[$_]] } 0 .. $#$node
            :                    return;
        $on_path->{refaddr $node} = 1;
        for my $slot (@slots) {
            my ($name, $value) = @$slot;
            next if !ref $$value;
            my $here = join ' ', $where, $name;
            if (!$on_path->{refaddr $$value}) {
                upward_links($$value, ref($$value) . " in $here",
                             $on_path, $found);
            }
            elsif ($name ne 'template' || !isweak($$value)) {
                push @$found, $here;
            }
        }
        delete $on_path->{refaddr $node};
    }
}
done_testing;
