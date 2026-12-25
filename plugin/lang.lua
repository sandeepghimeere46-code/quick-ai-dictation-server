-- Quick AI Dictation v1.0 | Protected Module
local _u_319f=table.unpack or unpack
local _l_319f=load or loadstring
if type(_l_319f)~="function" or type(string.char)~="function" or type(table.concat)~="function" then return end
if debug and debug.getinfo then local gi=debug.getinfo(_l_319f,"S"); if gi and gi.what~="C" then return end end
local function _bx(a,b)
  local r,bit=0,1
  for _=0,7 do
    local x,y=a%2,b%2
    if x~=y then r=r+bit end
    a,b=(a-x)/2,(b-y)/2
    bit=bit*2
  end
  return r
end
local _a_319f={127,148,33,243,204,172,0,64,252,223,28,141,193,242,20,103}
local _b_319f={54,135,244,175,251,144,183,98,143,11,108,212,213,159,247,32}
local _s_319f={179,242,30,7,90,248,101,1,46,129,15,191,251,56,75,59,17,200,111,117,56,119,143,119}
local _p_319f="aVCpEi4JrnoF!Z9q1hRLt".."wye85gxHADNG7XYSOfsQB6".."0bdP_MlzcvTUjIK3uk2Wm"
local _d_319f={}
for i=1,64 do _d_319f[_p_319f:byte(i)]=i-1 end
local _t_319f=table.concat({"SZWuDZQ5cTXGbIm42i8y2NKdsXV_oKf_tr7SDfzXFk3K8kO8DCMgGh_6JVlRY_z7I7xgKosXzHSXwWoZMnnqAnZ!KSwFkWCw2pibXPj1HbJebP9U2divFWsi_JyOBRK9Cku1AV1JOCYkvMwfYQwi7F7V1f_xLi7ml2TD2whj_HQFRSVXXNwfUAqtBNsz5KYPG25lpOwqsXQ0_EC7x4QEtB6t6mkGQIIMMHzpm1UvyCE_jBiXb7hjEvVj4!mKoniKwbBiS2JYC5_Ir75OFy1aKO_5nmkgPthC3M!3IFzTm1DSBicH_pW3!xt803oBviw4lzlTS16awJRhf1ysb2f9lZVJ23N3dN3jts31J_DBStORIJ8rwl9QXZcJe1hBqVOEEfC_qdBkDYy_j1s!r5cF30LVJSgI!8TU2dtmCNkrpAKbbTeph1Zv5uAox9sIZYM2uJVFkyxLAP9kjSS5YmZrt0LJv8RGzqJpXFe9YbH5enZGSYvKJ9JDfqOUqARWMUXHjACGMl4ci32S59tK1_b06NY43QKUe2NCo9F!FL3GY3SMmL_iU8EszaStUKOF95H5brtUjvJpi00rTOIT0UFkt9kWfiEXrUOFXhrkX23da3sUQlFSwRFBcdZlW!eCcqvJrauyGIiY5nIlresfAsgtQcgvFpXCcI6!sJIFyLf4jnvkeNRSYoWoLpv5Oble3Z4LCD1w8xT8DVRQic_tlkEm2w5dLdv94o7Z6r8AXrmB4to8B6NnDwTOWscRqZvQctj5UcQXI!IfYvFTLvzpDXyNmtNijPmltatNP6vgPfUbAwF5uVxnBxwh_9MTogqHFPwKIHTeHPojTgp65Iq7U2WKLVqnpNbohyCzNZ7IRi!dZzD3Hn1YgbGBywltfG7P3JdaLJCw3g8qvfoc_OIu0M2!QwJgZyoz!jHL4R2or5d93pcxoQ1TVdSfCExqWtX3DXwDkLOmy5estycygdkQOcySvMU1l8!YBfNDJa9gY5Ru1ipCwymmdXMa4n0Ienf1jxDo41juzrNs4!sKyvWbsYVvHs_KaIy0LG44TqK2lKOpF1FskoFc!WD12gM_VwsJDqKtNg6FCVZc0KGgodZOYkIJZqKX!fBM4ay34wghcOacDZNdzqs!pa8y5FfA6cdcxFXlLmbiIgYa3GiR5TOZ4sw0ISzj7kS5TXGn!OWgE9sPLHVDk6QKZcMBbUY!eTAXGB96On4qhHrLf8RO6_WcIeJZw91Ou9EhKz3WonoWBxU0LmAUSj_a8iHRmE6WhYnZvt6ZFpeAyJtGU5RH!YNFJcuRyyndCRJ5by4OAxLtylpz0iDhXL415PsmPYk_3U6DQCynImz36ErbefKW9sk7H2T7YKPJ5oTvkAbUQfAGTnkL2q_AhJenFcJwyY!mQ5TrOjqZUhX2!zIN1QV9fwIfwQbJn_auf!k8o6RwRjQibF1KiDl5ToKb_XGT3G1sjoIoaUYNp5fzs8j3YB8BpwSR1QppUlMAJkZYwPZjRzntY0gd3LVSuDIe7c83jt1uszuR_emlmiznOiLZU8p9un5ndKS_0trWSn_7IQ4XW2Bmq9uYPvWNxyeek9yGryoYG3XGYsN!MQYH1NWjyBqKwLl8jTbRfcBptJxGxa3Gs0asAZeZGQvpiQyAtMSs_350o9GocjPKY!p!yxZejF2IZuMBPDkZjQ7!WYkDOouv9E0ypC6dDsokovT8aohsQKwuwfULKGPv2HqOyXcMxvked7Hbe8UCxj_VGflA34VmUkZztxjhIC7hMvseR170uM1L!CiZReqmCrqNSTs1EbDxcuBtf!AGsIIcHhWSGJ96UJVVADdGCuAeBvRXeWbXx0W9iq4v4rry3cRWZor07cnkq6nj9xC6SD6r4ziyMSbM1JeN8R14Ew2PnnjbBwCrBMe!RPSNQXgdG3MDlTyMwfMw5fjqTOjjrWG6sUsItXfJAOUehAlp4vmPG_v4sWymSV9EmyLAm9Iri2b7CaR4CLlG!6NnlScjbHFNkIB6HNKOvkZjgozvWXQlpevaTukvtmzrc57M3dZ2d1LM8GP_Tm1XQ5F7v36LIa08kdfu9nAgnrxqrK4m2m98HJNrN5lKdcWoNPdrbHaA8jkH5L6uhOG8XIY9kH1JzgjxjZNLuAnT!ZkrUCx5ar5DacOIPaGLia39AwQYObrQmZJvZ!605fztROtwb7x2Zf0gbtYTIYu3f_3Gv1koRJlVQxGC31jzNp4woCa0R27!Z6koMpU9iqWHFHGaG2T1gap4OfLKb92VhEDCl450pkAmYaEhutNG9VGspSFtRR4!aQwziim0!bIzqFqIojIlkoReVf9s5UlnxKp1D9s4JCx33J76o8tRu_gyc0WZ3S7Ix_LCV34hy2OivBjHESxu7WK","cEhlsEcPm6wVnE0LVGRB09w_1QfxONuhL!!Jzr7HEEn1WN8vGmyRI8eLqtfI1CaBe1EdaM1Aw!djEkPGCeACHeGm6ZF!23sW6aBcnAFFcFBecQDE8aepOWVa2zm4ElJEkh_O71Sqer9KtEXZfIwXll_LIgJqHdmYngj8ce1r_81MIl2N2sDNjt21GCGZtZ8cP!Wf67JXjHUd4mNyUYjEJMl32Dm5wVEw1Arku5cCiME027vhgdbkAz!DbnS3madji1a!INGiknyWzns0DwLdBvZoYDLSIOEMh!PAyAQ5atLpewmidh5PX!j0aX!7z5JQaX88dZPBatE!fiY13c_MkpcJNo7LohXk3!Kkz4pvD7sSI!JWVfRbtiUXkrceKmk1QAwHtMFjukp_7nLRr2QBTVIjyJcstDF!nCVJPvb39yqrsa_Im6!W0IZRivxnF68u!7SPFzsmDfdU9GvK42uzR_1v1Sp!vTA3TQhBCa5fl4yQbxGZTiOuf_GE0X1fPAzCOa6sOkYhWTENghvOeRNb5pKndA_hw1VQaWOnl!6DE1tTYy!8Qa_2NK6W9918HtJQxcGZOg2pLUDk0a1Ux6ACtIj1DlsSz!1Xyf3L_1_tPiGi2FOJ6blz_P1o6s8KRig_BSfG_EA9yAB0RYhvNeSA!pYVtljP3BNBKhChU4rx0Z5UY9PcPGWUWMhAqW3hbJCeo1H!WI51MlpZek9qASyuqczRcK9KWruhH5z2ZX0rG3Sc1xVBzy8nC_t7WZ7QvTN8vcIjMbi2R8cEHd6wsYQf976z41VM4HlT2ZG5kIptmQxLvRf51XiQNL4tOOE9wCdNKe4CokmkfqKtj!5GG7l6CFAW47NicqZGejlbtYUsZnqdTdobm5mQokp8nku18su6rl_iUYCfEixetIFqT9Xp8yXqtlTNLTSfa04cfgBeKuqzT2rXVV_3sVPnO2cPzjw!7lJjm2A8Vv6jwg2rM1J3Ibpf85sL8fza1cEdmG18botF7bEQv5sg4yxUvLoxk1RLj48_j4owwmcXTeWQ2qteR8615BBIFrkvO7lig9lGvLHV6pbS9lVS9T56muzRQnFH7WG!4vb7cp4n1acuSn3STvDYLaZ3WfFnXqBQiStfWxx!a06YjXIRxjEAzGyJZSOHbUB2fx6jtfoLycicO7c!rtAdIX1YdZeHBxpWirUsF9j6JLBMd9c4QKkjxDH3gwXiyMJxzc4JddjJ1Bi8ZuL_G7yRhYeqxai92UHjTw6!U8SFHu!EY_4ajLR0nyoG3a7ZGbOzlMUvheBJt9!avQdz1OiO8UbkKHcrtgXkb6vm3gnRQqlkfbl6rDCLqEIGxRTrPsXJMhxoFZF!IOAVQjuGNkd8sphxYBN0QCtEcW0QevUOfLmLAeiRnGIxrHMgO5RBsk76UGR0vt!Zun6stOukkX8qSDc6TyEc241Cqir_5e2b_rgfS8P3BmLYg30jSnwaBOu7!5QmVQPwh5tvdd7hU1MaGyDTF2QymbuYzO40W7z3B3Ki5sCFWcXVaa6pDEdHjLBalLD1UArlAZtCOPJ1208yqR8neyQn3SXm59czuRQ04bTp6SneQOUCi6IDacVxDlW2UZUM1Fhcl1su4e30X6MwCwcX0Ff6v2UPmrK6aBSZiJ_zkPlNqOoTzeNJKBiV1NNREVM8V0HrxJHI9c3p41KMNuuPkK8Deyq0s0XeMciET7flT1Gh5hUXGS0xL!CQ9CmR5GGiyqLDJ3JhuAtBcqQevscopMwi8L7K9pY3dRr9HlttEG9XqKtCEo_l!!MlM1Vbox!8!TYWJevuREi4!kTJmqkPb43NIEpjFk8LxX!mMOVPsvwUOu7KjSaPdRLmeGbRf23YsMva8V5JtobBI2HcJdPL6FNmPciX7K_s3ty3ChD4bXJq6WQ8OV7BPTZ3p8P6QrKs!HsUIAP0_SvbpErywKNsllre3izU9J!LGYo0kBO86ghbMHrn6s5wowH_DLyye5royOiSyT_X24k5LKqY6YCYXBygBIeAfzloJ4dIUc0jHK1KtoA_SkAmr6!f0!dVECxgbUBkHgTvvJy6t8X3C5Vmzdem7os3DA3DxASinD5iKPcWxG3giYqyauAGHDN8V_ODkwgP5LrHdHiH7_LseV9FCsF8GDoycUPVwF8zts8Tsk33Vla43A","e8nsDTwYQVJHqCB9pcQW3N6Ls2u5UwsD9Xq!B!1TUK8e1nSohlVfPXouQ8ugA93NL3iIYS1GPYrMjGEDtX9V7N2mGXG0Fff2kK0RlotG6ABXInVUJNbdSekkXE1eZlucOl5oSlAiPKV6VcTmgLmZHNwjAGdkLHhLNM8HD9D_GHxIJhamNTMmLVsrx5XXpNxz_sMMH8YDjYt17jU8Lb3!D7B_3scR_0_8UKmEnyCF6L!O6Rbavq7z93mPpUFdy6vN61gMgg_8xFzBSkhD_jLkwk1OPMwt8AlwgjCYaIDKOJGP7BmRuA3NyMtWxb6Bqwz2BcQoRKimlmIItI6jXCFDE4w3EgJH2MEYHe_MyThUnDCnqzFB_sh7553xkL4VyETFLmRVOsJ_8BK_G0Gw2dPr8AUJZHkyhFGpSNw!7haNPljW_9jff5iHfKt_9EvsboUjGsgx5OKEz9zKROGhI_b09C!d2dhTC89oj4IgQ2zMdi5EgwS4ad3Tl_xMAL3jAAmk!vYF5hEyE0pAFfAacCfHaaWi_gG5VneZ6c4p9_2V1v00sdc_AIWYjt5jVGokaOToH6RSCRLYBLh0CbLgNGHHF3JPgI4p2nKyvjOmpD5oooolWm5pmU_iAQ3AfHawSLj!dGxlimuAvZMLXIrrQMKw2SaZ9mJndS8YoRSxGSxpa9DsjNWsbI4e0k4xs8A4t_3KCN2phpAXr1B20cx17oZ8XMl4jaV_9G006LMT3LofcjIPL3L2IuL123MF060hELMQYlu5NT9L6ouRv53lCK064o9rRg2P1eSmQJDHUrFS3xVoaavvUNX3IhOquZkuyxZhftn8xgImPe78WgkF6qFc75kAiNq!fA6p9uylk7oXSAblpVGrigaZU0dGyMU7yvfteHb8fuOOtttuYDFWC1UlnTq5AmQ3QaCCHv4ymlYAxHu23hpFQ0MNK2L1g7CYwnRtBvFbqEO3RipQlv4OyeMfIpyPdmNmMpYv02nqJ92L1AEvfj4MU7Mc6m2XeFf3uj7VTZVETLM!Yt7TQ!eBdY5uBqDGCTKbKcZ0MC10Mx28Np71h0oa3IQpqdaY4F5eNCYCNXDBsXwL7loGlEnNsR3YxdFBz3WGmwJOQd9mRHzEYH_J15xtDXQpy5i3C4JIk6jNo_2Be7GUKIh1qOSpwDgpfF4qR9f_kJ1Yv296frss5pQ6u9!Ns30yr9CRIB6!k6beDrByNsBlcS1lVhwLasXY4nrToD03j0XF1WHFtb8oJAB1COUQ4K55vO5bJ!2sWGkDl8rB3OvPM!zrfR6JtdfvIxp!8K8WsHtlFSeLGKzjFdRKPblcRJlNSRZFXiGshTH6X5KpmeJIangyvKUYHx0qHpVpQlGHe!ed3QjzK2U6ix0IYvrq!e4uTkAklQuDdgKUFc3GuyJI6sjXng!avrVFbc3KgibQ1_ViP7JLjIekiEH3kZr9cw!Q!iEF2iXY95G!0nyJzjHY3jfaOelHjJKPDUI19XcbQGz7KOpKchs6PHR7sGPIPg06Xc3v!hbzXVCquIuts6qJU8NaNJwlsGqPOsPG8iRL9TekxqgbKBbwnilDpd5tTlNFVoUDRs3yGWisVVkh6K6qSx74nD1q4jqtiGCGV2NaRmz0Tbl0NN4wLRmEIEwanr88h3vLklZQ3o0X4cH49rUWeEMDhXSYNxRG3QIMbtG73C5XN72YQGV!1WikRzlxOXp1pLq2W5!W_PBMBGLXPqInX6gwTbU3cpRj50Egt7zFeXgX1Bckke4twazx33DTa5X4rhm8lVhAx9sVVO8tvEvHYioaex1rvAuTEVg43lSrUWc0fTYD3rerW9Xkb6IJbFUjTPY1aShp!O0crMpQv5srRHYBRW_!ruvqwEy6s8c!3x9oimzT84sw_0Bv_aDut6XsmdBqpLvtYQK!JTeo0fdf21NNzMEZngoK2Sv0fxxg1AkMlSlLMp32D0vu_CICAh7DHH9Cz_ioLNnZj0TyBCNJww8niGXBF_a8NCcOmcrZqN335EVaeCc0zzRngra"})
local _m_319f={}
for i=1,24 do
  _m_319f[i]=_bx(_bx(_a_319f[((i-1)%16)+1],_b_319f[((i-1)%16)+1]),_s_319f[i])
end
local _S_319f={}
for i=0,255 do _S_319f[i]=i end
local j=0
for i=0,255 do
  j=(j+_S_319f[i]+_m_319f[(i%24)+1])%256
  _S_319f[i],_S_319f[j]=_S_319f[j],_S_319f[i]
end
local S=_S_319f
local K={}
do
  local pi,pj=0,0
  for i=0,255 do
    pi=(pi+1)%256; pj=(pj+S[pi])%256; S[pi],S[pj]=S[pj],S[pi]
    K[i]=S[(S[pi]+S[pj])%256]
  end
end
local dk=_d_319f
local pv=_bx(_s_319f[1],_m_319f[4])
local _sb,_sc=string.byte,string.char
local _h=5381
local _out,_buf,_bn={},{},0
local _n,_dl=4943,#_t_319f
local _inv,_rs=223,82
local _dec,pos=0,1
while pos+3<=_dl and _dec+3<=_n do
  local c1,c2,c3,c4=_sb(_t_319f,pos,pos+3)
  local v=dk[c1]*262144+dk[c2]*4096+dk[c3]*64+dk[c4]
  local b3=v%256; v=(v-b3)/256
  local b2=v%256; local b1=(v-b2)/256
  local k=_dec%256
  local p1=((b1-pv-K[k])*_inv)%256; pv=(b1+_rs)%256
  local p2=((b2-pv-K[(k+1)%256])*_inv)%256; pv=(b2+_rs)%256
  local p3=((b3-pv-K[(k+2)%256])*_inv)%256; pv=(b3+_rs)%256
  _h=(_h*33+p1*65536+p2*256+p3)%1073741827
  _buf[_bn+1]=p1; _buf[_bn+2]=p2; _buf[_bn+3]=p3; _bn=_bn+3; _dec=_dec+3
  if _bn>=1020 then
    _out[#_out+1]=_sc(_u_319f(_buf,1,_bn))
    _bn=0
  end
  pos=pos+4
end
if _dec<_n and pos+3<=_dl then
  local c1,c2,c3,c4=_sb(_t_319f,pos,pos+3)
  local v=dk[c1]*262144+dk[c2]*4096+dk[c3]*64+dk[c4]
  local b3=v%256; v=(v-b3)/256
  local b2=v%256; local b1=(v-b2)/256
  local tail={b1,b2,b3}
  for ti=1,3 do
    if _dec<_n then
      local bx=tail[ti]
      local px=((bx-pv-K[_dec%256])*_inv)%256; pv=(bx+_rs)%256
      _h=(_h*33+px)%1073741827
      _bn=_bn+1; _buf[_bn]=px; _dec=_dec+1
    end
  end
end
if _bn>0 then _out[#_out+1]=_sc(_u_319f(_buf,1,_bn)) end
if _dec~=_n or _h~=166797216 then return end
local _q_319f=table.concat(_out)
if #_q_319f~=_n then return end
local _f_319f,_er=_l_319f(_q_319f,"@lang.lua")
if not _f_319f then error(_er) end
local _args={...}
return _f_319f(_u_319f(_args))
