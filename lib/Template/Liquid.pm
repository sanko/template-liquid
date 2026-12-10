use v5.40;
use experimental qw[class];
use lib '../../lib';
use Template::Liquid::Condition;
use Template::Liquid::Context;
use Template::Liquid::Expression;
use Template::Liquid::Filters;
use Template::Liquid::Utility;
#
package Template::Liquid::Control::Break {
    sub new ($class) { bless {}, $class }
}

package Template::Liquid::Control::Continue {
    sub new ($class) { bless {}, $class }
}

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

class Template::Liquid::Node::Capture {
    field $var_name : param;
    field $body : param = [];

    method render ($context) {
        my $captured = join '', map { $_->render($context) } @$body;
        $context->set( $var_name, $captured );
        return '';
    }
}

class Template::Liquid::Node::Break {
    method render ($context) { die Template::Liquid::Control::Break->new }
}

class Template::Liquid::Node::Continue {
    method render ($context) { die Template::Liquid::Control::Continue->new }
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

class Template::Liquid::Node::For {
    field $item_name   : param;
    field $collection  : param;    # Raw expression or (start..end)
    field $reversed    : param = false;
    field $limit_expr  : param = undef;
    field $offset_expr : param = undef;
    field $body        : param = [];
    field $else_body   : param = [];

    method render ($context) {
        my @items;

        # Check for range: (1..5) or (start..end)
        if ( $collection =~ /^\((.*?)\.\.(.*?)\)$/ ) {
            my $from = $context->resolve($1) // 0;
            my $to   = $context->resolve($2) // 0;
            @items = ( $from .. $to );
        }
        else {
            my $val = $context->resolve($collection);
            @items = @$val if defined $val && ref $val eq 'ARRAY';
        }

        # Apply offset
        if ( defined $offset_expr ) {
            my $offset = $context->resolve($offset_expr) // 0;
            if ( $offset >= @items ) {
                @items = ();
            }
            elsif ( $offset > 0 ) {
                @items = @items[ $offset .. $#items ];
            }
        }

        # Apply limit
        if ( defined $limit_expr ) {
            my $limit = $context->resolve($limit_expr);
            if ( defined $limit && $limit >= 0 && @items > $limit ) {
                splice @items, $limit;
            }
        }

        # Apply reversed
        @items = reverse @items if $reversed;

        # If collection is empty, render optional {% else %}
        if ( !@items ) {
            return join '', map { $_->render($context) } @$else_body;
        }
        my $length = scalar @items;
        my $output = '';
        for ( my $i = 0; $i < $length; $i++ ) {
            my $forloop = {
                name       => "$item_name-$collection",
                length     => $length,
                index      => $i + 1,
                index0     => $i,
                rindex     => $length - $i,
                rindex0    => $length - $i - 1,
                first      => ( $i == 0       ? true : false ),
                last       => ( $i == $#items ? true : false ),
                parentloop => $context->resolve('forloop')
            };

            # Push scope containing loop item and forloop helper
            $context->push_scope( { $item_name => $items[$i], forloop => $forloop } );
            my $iteration_output = '';
            my $interrupted      = false;
            eval {
                for my $node (@$body) {
                    $iteration_output .= $node->render($context);
                }
            };
            if ( my $e = $@ ) {
                if ( ref $e eq 'Liquid::Control::Break' ) {
                    $output .= $iteration_output;
                    $context->pop_scope;
                    last;    # Exit entire for-loop
                }
                elsif ( ref $e eq 'Liquid::Control::Continue' ) {
                    $output .= $iteration_output;
                    $context->pop_scope;
                    next;    # Skip to next iteration
                }
                else {
                    $context->pop_scope;
                    die $e;    # Rethrow actual errors
                }
            }
            $output .= $iteration_output;
            $context->pop_scope;
        }
        return $output;
    }
}
class Template::Liquid v2.0.0 {
    field $nodes : param = [];

    sub parse ( $class, $source ) {
        my @tokens = Template::Liquid::Utility::tokenize($source);
        Template::Liquid::Utility::trim_whitespace( \@tokens );
        my $ast = $class->parse_node_list( \@tokens );
        return $class->new( nodes => $ast );
    }

    sub parse_node_list ( $class, $tokens_ref, $stop_regex = undef ) {
        my @nodes;
        while (@$tokens_ref) {
            my $token = $tokens_ref->[0];
            if ( $stop_regex && $token =~ $stop_regex ) {
                last;
            }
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

                # {% capture var_name %} ... {% endcapture %}
                elsif ( $tag_body =~ /^capture\s+(\w+)$/ ) {
                    my $var_name = $1;
                    my $body     = $class->parse_node_list( $tokens_ref, qr/^\{%-?\s*endcapture\b/ );
                    shift @$tokens_ref if @$tokens_ref;    # Consume {% endcapture %}
                    push @nodes, Template::Liquid::Node::Capture->new( var_name => $var_name, body => $body );
                }

                # {% raw %} ... {% endraw %}
                elsif ( $tag_body =~ /^raw$/ ) {
                    my $raw_content = '';
                    while (@$tokens_ref) {
                        my $tok = shift @$tokens_ref;
                        last if $tok =~ /^\{%-?\s*endraw\s*-?\%\}$/;
                        $raw_content .= $tok;
                    }
                    push @nodes, Template::Liquid::Node::Text->new( text => $raw_content );
                }
                # {% echo expr %}
                elsif ( $tag_body =~ /^echo\s+(.*)$/s ) {
                    push @nodes, Template::Liquid::Node::Variable->new( expression => Template::Liquid::Expression->new( raw => $1 ) );
                }

                # {% break %} and {% continue %}
                elsif ( $tag_body =~ /^break$/ ) {
                    push @nodes, Template::Liquid::Node::Break->new;
                }
                elsif ( $tag_body =~ /^continue$/ ) {
                    push @nodes, Template::Liquid::Node::Continue->new;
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
                    my $cond_obj  = Template::Liquid::Condition->new( raw => $condition_str );
                    if ( $type eq 'unless' ) {
                        my $orig = $cond_obj;
                        $cond_obj = bless { eval_sub => sub ($ctx) { !$orig->evaluate($ctx) } }, 'Liquid::InvertedCondition';
                    }
                    my $branch_regex = qr/^\{%-?\s*(elsif\b.*?|else\b|$end_tag\b)/;
                    my $current_body = $class->parse_node_list( $tokens_ref, $branch_regex );
                    push @branches, { condition => $cond_obj, body => $current_body };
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
                            shift @$tokens_ref if @$tokens_ref;
                            last;
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*$end_tag\s*-?\%\}$/ ) {
                            last;
                        }
                    }
                    push @nodes, Template::Liquid::Node::If->new( branches => \@branches, else_body => $else_body );
                }

                # {% for item in collection [reversed] [limit:n] [offset:n] %}
                elsif ( $tag_body =~ /^for\s+(\w+)\s+in\s+(\([^)]+\)|[^\s]+)(?:\s+(.*))?$/s ) {
                    my ( $item_name, $collection, $modifiers ) = ( $1, $2, $3 // '' );
                    my $reversed    = $modifiers =~ /\breversed\b/         ? true : false;
                    my $limit_expr  = $modifiers =~ /\blimit:\s*([^\s]+)/  ? $1   : undef;
                    my $offset_expr = $modifiers =~ /\boffset:\s*([^\s]+)/ ? $1   : undef;
                    my $for_regex   = qr/^\{%-?\s*(else\b|endfor\b)/;
                    my $body        = $class->parse_node_list( $tokens_ref, $for_regex );
                    my $else_body   = [];
                    if (@$tokens_ref) {
                        my $boundary = shift @$tokens_ref;
                        if ( $boundary =~ /^\{%-?\s*else\s*-?\%\}$/ ) {
                            $else_body = $class->parse_node_list( $tokens_ref, qr/^\{%-?\s*endfor\b/ );
                            shift @$tokens_ref if @$tokens_ref;    # Consume endfor
                        }
                    }
                    push @nodes,
                        Template::Liquid::Node::For->new(
                        item_name   => $item_name,
                        collection  => $collection,
                        reversed    => $reversed,
                        limit_expr  => $limit_expr,
                        offset_expr => $offset_expr,
                        body        => $body,
                        else_body   => $else_body
                        );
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
} package Template::Liquid::InvertedCondition {
    sub evaluate ( $self, $context ) { $self->{eval_sub}->($context) }
}
my $template = Template::Liquid->parse(<<~'END');
    === Example 1: {% capture %} ===
    {%- capture announcement -%}
      Attention, {{ user.name | upcase }}! You have
      {%- if count > 1 %} multiple alerts{% else %} one alert{% endif -%}.
    {%- endcapture -%}
    Result: {{ announcement }}

    === Example 2: {% raw %} ===
    {% raw %}
      In Vue or Mustache templates, expressions look like {{ user.name }}.
      Even control tags like {% if admin %} are rendered verbatim!
    {% endraw %}
    END
print $template->render( user => { name => 'Alice' }, count => 3 );
