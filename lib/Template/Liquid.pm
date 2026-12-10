use v5.40;
use experimental qw[class];
use lib '../../lib';
#

class Template::Liquid::Node::Text {
    field $text : param = '';
    method render ($context) {$text}
}

class Template::Liquid::Node::Variable {
    field $expression : param;

    method render ($context) {
        my $val = $expression->evaluate($context);
        return '' unless defined $val;
        return join '', @$val if ref $val eq 'ARRAY';
        return $val ? 'true' : 'false' if builtin::is_bool($val);
        return "$val";
    }
}

class Template::Liquid::Node::Assign {
    field $var_name   : param;
    field $expression : param;

    method render ($context) {
        my $val = $expression->evaluate($context);
        $context->set( $var_name, $val );
        return '';
    }
}

class Template::Liquid::Node::If {
    field $branches  : param = [];    # Array of { condition => ..., body => [...] }
    field $else_body : param = [];

    method render ($context) {
        for my $branch (@$branches) {
            if ( $branch->{condition}->evaluate($context) ) {
                return join '', map { $_->render($context) } $branch->{body}->@*;
            }
        }
        if (@$else_body) {
            return join '', map { $_->render($context) } @$else_body;
        }
        return '';
    }
}

class Template::Liquid {
    use Template::Liquid::Condition;
    use Template::Liquid::Context;
    use Template::Liquid::Expression;
    use Template::Liquid::Filters;
    use Template::Liquid::Utility;
    #
    field $nodes : param = [];

    sub parse ( $class, $source ) {
        my @tokens = Template::Liquid::Utility::tokenize($source);
        my $ast    = $class->parse_node_list( \@tokens );
        return $class->new( nodes => $ast );
    }

    # Recursively parses tokens until an optional stop regex matches
    sub parse_node_list ( $class, $tokens_ref, $stop_regex = undef ) {
        my @nodes;
        while (@$tokens_ref) {
            my $token = $tokens_ref->[0];

            # Check if we hit an enclosing boundary tag (elsif / else / endif / etc.)
            last if $stop_regex && $token =~ $stop_regex;
            shift @$tokens_ref;

            # Variables: {{ ... }}
            if ( $token =~ /^\{\{-?\s*(.*?)\s*-?\}\}$/s ) {
                push @nodes, Template::Liquid::Node::Variable->new( expression => Template::Liquid::Expression->new( raw => $1 ) );
            }

            # Tags: {% ... %}
            elsif ( $token =~ /^\{%-?\s*(.*?)\s*-?\%\}$/s ) {
                my $tag_body = $1;

                # {% assign var = expr %}
                if ( $tag_body =~ /^assign\s+(\w+)\s*=\s*(.*)$/s ) {
                    push @nodes, Template::Liquid::Node::Assign->new( var_name => $1, expression => Template::Liquid::Expression->new( raw => $2 ) );
                }

                # {% echo expr %}
                elsif ( $tag_body =~ /^echo\s+(.*)$/s ) {
                    push @nodes, Template::Liquid::Node::Variable->new( expression => Template::Liquid::Expression->new( raw => $1 ) );
                }

                # {% comment %} ... {% endcomment %}
                elsif ( $tag_body =~ /^comment\b/ ) {
                    while (@$tokens_ref) {
                        my $next = shift @$tokens_ref;
                        last if $next =~ /^\{%-?\s*endcomment\s*-?\%\}$/;
                    }
                }

                # {% if condition %} or {% unless condition %}
                elsif ( $tag_body =~ /^(if|unless)\s+(.*)$/s ) {
                    my ( $type, $condition_str ) = ( $1, $2 );
                    my $end_tag = "end$type";
                    my @branches;
                    my $else_body = [];

                    # First branch condition
                    my $cond_obj = Template::Liquid::Condition->new( raw => $condition_str );

                    # For unless, we invert the condition
                    if ( $type eq 'unless' ) {
                        my $original_eval = $cond_obj;
                        $cond_obj = bless { eval_sub => sub ($ctx) { !$original_eval->evaluate($ctx) } }, 'Template::Liquid::InvertedCondition';
                    }
                    my $branch_regex = qr/^\{%-?\s*(elsif\b.*?|else\b|$end_tag\b)/;
                    my $current_body = $class->parse_node_list( $tokens_ref, $branch_regex );
                    push @branches, { condition => $cond_obj, body => $current_body };

                    # Handle any elsif / else tags before endif/endunless
                    while (@$tokens_ref) {
                        my $boundary_token = shift @$tokens_ref;
                        if ( $boundary_token =~ /^\{%-?\s*elsif\s+(.*?)\s*-?\%\}$/s ) {
                            my $elsif_cond = Template::Liquid::Condition->new( raw => $1 );
                            my $elsif_body = $class->parse_node_list( $tokens_ref, $branch_regex );
                            push @branches, { condition => $elsif_cond, body => $elsif_body };
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*else\s*-?\%\}$/s ) {
                            my $stop_at_end = qr/^\{%-?\s*$end_tag\b/;
                            $else_body = $class->parse_node_list( $tokens_ref, $stop_at_end );
                            shift @$tokens_ref if @$tokens_ref;    # Consume endif/endunless
                            last;
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*$end_tag\s*-?\%\}$/ ) {
                            last;                                  # Block closed
                        }
                    }
                    push @nodes, Template::Liquid::Node::If->new( branches => \@branches, else_body => $else_body );
                }
                else {
                    warn "Unsupported or stray tag: $tag_body\n";
                }
            }

            # Static Text
            else {
                push @nodes, Template::Liquid::Node::Text->new( text => $token );
            }
        }
        return \@nodes;
    }

    method render (%assigns) {
        my $context = Template::Liquid::Context->new( scopes => [ \%assigns ] );
        return join '', map { $_->render($context) } @$nodes;
    }
}

package Template::Liquid::InvertedCondition {
    sub evaluate ( $self, $context ) { $self->{eval_sub}->($context) }
}
my $template = Template::Liquid->parse(<<~'END');
    {% if user.role == "admin" %}
      Welcome Admin {{ user.name }}!
    {% elsif user.role == "editor" and user.active %}
      Welcome Editor {{ user.name }}.
    {% else %}
      Welcome Guest.
    {% endif %}

    {% if tags contains "perl" %}
      Topic includes Perl!
    {% endif %}

    {% unless user.banned %}
      Your account is in good standing.
    {% endunless %}

    {% if empty_list == empty %}
      List is empty as expected.
    {% endif %}
    END
print $template->render(
    user       => { name => 'Bob', role => 'editor', active => true, banned => false },
    tags       => [ 'programming', 'perl', 'liquid' ],
    empty_list => []
);
