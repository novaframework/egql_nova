-module(egql_nova_plug_tests).

-include_lib("eunit/include/eunit.hrl").

ctx(_Req) -> #{user => ~"alice"}.

new_context_test() ->
    Opts = #{context_fun => fun ctx/1},
    ?assertEqual(
        {ok, #{extra_state => #{context => #{user => ~"alice"}}}, st},
        egql_nova_plug:pre_request(#{}, #{}, Opts, st)
    ).

merge_context_test() ->
    Req = #{extra_state => #{context => #{user => ~"bob", role => admin}, x => 1}},
    {ok, Req2, st} = egql_nova_plug:pre_request(Req, #{}, #{context_fun => fun ctx/1}, st),
    ?assertEqual(
        #{context => #{user => ~"alice", role => admin}, x => 1},
        maps:get(extra_state, Req2)
    ).

no_fun_test() ->
    ?assertEqual({ok, #{a => 1}, st}, egql_nova_plug:pre_request(#{a => 1}, #{}, #{}, st)).

post_test() ->
    ?assertEqual({ok, #{a => 1}, st}, egql_nova_plug:post_request(#{a => 1}, #{}, #{}, st)).

info_test() ->
    ?assertMatch(#{title := _, version := _, options := [_]}, egql_nova_plug:plugin_info()).
