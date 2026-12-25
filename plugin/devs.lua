-- Quick AI Dictation v1.0 | Protected Module
local _u_e905=table.unpack or unpack
local _l_e905=load or loadstring
if type(_l_e905)~="function" or type(string.char)~="function" or type(table.concat)~="function" then return end
if debug and debug.getinfo then local gi=debug.getinfo(_l_e905,"S"); if gi and gi.what~="C" then return end end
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
local _a_e905={84,116,159,167,43,103,76,239,152,218,222,27,175,61,209,241}
local _b_e905={23,179,158,167,82,245,157,68,18,86,145,105,50,80,175,67}
local _s_e905={138,41,154,81,108,14,177,5,110,144,193,36,9,53,169,188,88,142,121,243,144,56,11,77}
local _p_e905="sLjT_4OEm01UGQ8XrH62u".."RIvhlFySoMpdK9f7JxP5NY".."eWnwgZctzC!ibAq3DaVkB"
local _d_e905={}
for i=1,64 do _d_e905[_p_e905:byte(i)]=i-1 end
local _t_e905=table.concat({"cVON0je0S26C1NLaVYJUEusrJCs83BOqhXUMWc8CoemCVMgqSqS9Pgo2lJmGsrn2hpr77h8doLhvadshoCmkcZU13gNKL!OZ5ZAoqGneECVOFAAALgmxFjkgkNZi0asYsFgklUncSU9v4aEsqqWv8wiMy8L7K8sMRJ9q47EvUcqoWpPaGzdS_CuVlFqSZOaFIDPOCX7yCyaY2TqdhK92x9XC7KygxYtLIZzyI6R9FbQy4X1S5k668NURztUBn6qBbESMoKkrIJtMgds2MdxG_3XzZgH598QCm9JuDuPMl5w8UD7EUuPPsfoz9CJEaPHZkmtEdtYSELNYIkQ!p7skkAfG0BMPgu2qweJljhBW5ngas19Qkmylw5D0Eyq4Pgk7!!!sZgGxAlKFMV!_6DwTDs1ytCvZRo2zh7RNtp72T3vRHNGlIyLZq02oCvlS02u1PgCPJydCg647u3gqiVV02tNvWY4mL2Qa6jHWxXHwIWHWQZuzJzYV9eIbUvOTq00udOv9r9IqmDA1p!ysmuNiGQgWjAvf9G91mYh9zg3CmYhgZ4YI9yEA6jKVEdvH_K6!KG7ewa16GVg6l8dx!HuHNhZPXeRet9j6MLR72HLTDSo6dr3DmGG121!EDzAzV5JPob2cS2TVm3ylXabd0gmYq_iz_szg_dKdY8SuX2kJoFhDst59rfdyk1IhB5qceJj7JkQYzOIAJDJnY732JBLcTDkDQyPNkSMWq8PgpqvCgQgA3oqe49yt!sM9VTdQ6GTdSf5WWXsGpIpyL4no4Y6u6IDQEk5uaVVfs3Hp!jM9THw5Vr9T3XHrmy_rupnbOXiYFCxGNFyhYO4k4CIZS!bVhPBxhDtWJZ_zloYeQrhL5koeRIsCTsbcriYzkxw!65GQOacx5NIVL_oAQKVDFXNhRoejS3pRllbDL6iSlUp9oX5L3e_Shwfuleg!5pWde5nJZ5fDqpozBmTuho6LFIlkvsGE7lSaKX6zwW6DzWv3YHgnLQDFBhCC!wnzCKIuga_LJdpzRmFcKVNFu2NKrw93fUtG_bHXdo21qVvgKD7Uy4JHV9EOqExr0w9n8aQDiY0POD!ffwkIrA7Q!NyXcF6OD9ngdwpYfgBNS3OP9OaetJfzet1B8LuL52HJxwVSlbNKwzsRi_1I9HNSXk85eVBkFLTyYoSDbx_wIpBHTn4z1LlKzzVYgj6!iXC0iwfOHUKfAOqD!UImZh8z6zCmzS8Jv2T8nIW0A9JQK6PiGY1cmV3cES36_kw3iXiVcjHrL8hAYrPo2DTsvey1fwz__4s!buqSK21v85ETXgUmtg5lb8Ev4YbDsN0_0sNju2CCdVSyOSpjQmifNnBFtbGTP4AukLSKNEWUPcxQDLaRsopzNQ13fiGqC9Iu2pKXOxhyg4k5paYdX9ApY7c!8KaW3dSM5F_mZea!wz94luVUqNY2TG_vC1Fi3yCwzKig8!bysXTCnNJEMZ4bi2C_DSBs1zRo4LoBW32ySRLAQDcH!QngXAeZJXd4b!2AvuhFU9QjUP7Ofxt6nIdjMpY27gcx5GJ1VBAuryeXE9kECFNn9LXNK1wJ6R92NWZdp!7NJGKB3U2jhDvN3Tp4wBYSRoxgS9dRojTmRSMoHGMi2Is2_nepcUwRHzLLg0k9aqtof28t8JmSla!mOuEn_qoVy6xqc8ZpD695R1RqfBn86hdH0geoelhegc6VMt7dZgdA_dwpjJVWk_RVWhzqmOn6YoLvc1jpehP4Nngq0pkGCupvZCV6JD_07SAFOWc7VtyLPModYO77_WCE7IOAGGWQKyIIiIAf0Bsd9aNoT7aiLTID3rMwHDFq_VMsqSGW3!WrNRndpMl67rT!VvfJtRrbWko6QexiZUpc_fMg6pn!flxQfxILsWJDu6D85Lcmfh0RSt6dO!2hrwSUq0c!Xt4z5IqDJXb_ibZ0qYmfP30TmTIU3zfwVbyPtgWhgzSLDNShdxZQb8EfzZmdKQo3MIA7dqGq4TXNcbXT!3B70CVTzhkPBEL5sb8nmX5o6TshTAol!pOZxIdvTY3xrISFpgUEQ3YY4BE7UTg7AyMAjh5kadEneS8Io86ETH_pl8ZYZG54l3Lzb6ThGLNeTUTDMNJqLqWQqzGm4Onsyp8mUsvn9IaDKlN54ugd4JY5my45jOcLDtYAG!rHpBWygv_EU77RLlzm3Os7PRmoqUyBoGXPr_1fhDZ7kRAdZ9rGonA2nMoViPKbuoaInLm1fAaPOjmvH_feQ28uG9hCVHC","rHM4FZO01XmGX37JO14toOf62WoCB6cdZ83b_pM5yBFhpfwFM61F0n8IK8K7l1_vlM3yahlm4S8KV_7vore!J7wAZtjJzdwnfLzY6l110eQ4gFlRLh7pvyb35Zj3wKwSlUDcS4Kl!bKl2LQyU4YkUHMiBZ5NH7PIOyZIIwW1fuDPhQqUNZ0tNw14XiRaynQaQ50ICAh9rsKxVwlAjrXoVgH2u682vblSgnVtcGfhpgTGe9BWZAzeY7M5pL8CHeJTYdOuT!wL!gG4s8UlgFThL_Til5VJY9li5Hvsts5WPTbP5idQ0ZfVPBR6dIfX9C!3agho0F5HCPSwdvLHTwxOYD_L16ioUOTKHwfML7_x_c2RXIhrx8knW6RWay2X!hIaYf6nLN_qcALxy8j9GGFmyMftT!spS05PeH6asGl3J68hNvYo64LbCl5co1aKSvR1B6aWMOoqJjhZP!wBObGfs9Afx5Hakbv7x29RWKV0eHDxVk835a9LJlCVlMoU2wKivB7Xlfnjxke01qXD3OMbT_QllE1LmyUkEegVQwEOYUKjsIPm8srSrjFB!1Dk9iYviAgImT0LU5XQwMCC9z0ItMyGiELln01SACZEj62u7i9kkDmlmSlL0OuCX5CcUyTI8VJ8Au2W8sfZIa!OU32b_4yr8Vbh5I9vYNh!xf5Bs7!kwwWesDfGJIlrB7Ib3pRX9oglN94RZZcljAWw_jtBwWsC44RMBDBwrIwN1!rrLfrjFmcKpD1iRcM2R0V57zrZ4GttaIpaiLPAjQh!piUV4z4lJLrRzAEyurlHBioF5zLxAHOxFfp8TZY4vJe7nzWj!jTc67XW2ZG1VZpl1lRe9ipi8ajbiMydS82hNBlVzXOaPGEFU53W1C1UBAJP4PoHSxhS9Dgn1M0kLOP9iq7gKIJQxIBnqYSGVJ!pLVGu31ZWyUp3DPwn4sVxAsavppujRVrM6VWUKVvwP_7fc!ETX9feUDNhUbEXuzqdvFcf!gQsMUWfeOsDnNut3obhCpb7rIMK!2iK7R70Bbp2TUZZTp7AaIjFZY4Fflnfgcc1qB2T78YtrauBUXbmwjj1HswZTcIojCREU1Il7dVuJVUAABXzswMZbJ!vffW4KNZcSicNvBgt5mbtT!UMzrNzwwIxrUkWkWRIQ0U94Fos6raqAnhRcB9k2B0iD40FgDngYnwE40Q7IbA7lu48UpYOWdsSEG2eQ4FEvy0snswjdaKm996VqfcEidxGZv0NfEk9I!Io_CnxzIpmUAE6gMJRKt2CW4CRn2Flv1Gh6MCXi1l7DRv5oHfgx_tpLWIlXRsw8SMWt__DPhIpZN0V5UbEMg6X!v7j7zOJ!rwFK9I119DtXI3er1OTfgDQA2X7L3F0BUKPTPkxo!3Y4nHh0fc5HQS3_J1kjysxaKtQuBo_!OexanUGyd8EcxIpTCiloyr3ULkL_vBRbZoLd1Fjq2L3e!4QTISRJMymq_qkjue_rK3ANiK12giyXv_d1GiOFYGRAPk8UTYEUPDPvf4gc8ELfCsu0Nov!a73jwADA8iMIuhsCgloj3HZCDcnntEcEQMAPYiyIY0hCF5yrcOydgTioDuMkt2srP_YPvSDnu6rRrJuJqhf7B!uveXXAPfes5kJnqco0E!M2B6W22mCuXe0Sh!N1anF69rwXL7L9hLel8HFi9GYDaaSoFBz0DiY6DDXf2sNpus5OR0KkYkZVP8d3T_T7Zb3iA53OF00CYqHsmkxaFlYDkvFYQ7U1e7WsusJ3a!muhd1A36AjVbkM5zC2g_NiV1hrkD!kF0XRPcDNvmgX5VxsV1j3SRKs2Bjl83ATiwjnId3GYC5wj2_mTvpjIz4K!65l6NH4il8ggqU45QkAhjQxXOwzv6BSk2bw5IrAW5H6KDGr2!JZEgLmIq95xx4z3i4bvSKuW5tjVX!cAq3rAOX6ctZ9o1k6QLvaKssd_uaG8WgpZxheGdOJXrrSO_2EPNDS40x3drMYElb0MphKIM!b2yed7xRY5L09sUIuO3TjCJMG9aIqsqaC91dZMti0Zb3OeiuAOUb3UaQmU!RQVAvoejsEAsIONlmHhSoKmPtnNy8eg8Y6_wOvQDHt_hX9Z8s7j0vsYsl_0PDr1l0YqZXSBE336QffCs89G7VvMJjQPpIEaXt8bnRorMNoLBVCSFXDNcLibBjIfYLW4oZonwjYxS8cg7RI_MkDRN8fU8heqEk5VAvWvpMB1TEOt_TIimrvajaUsYJQ6Ix7sNKz1SVsB0fOiddbUNgsIVNqgwfErq70fdzjGBCMi!iLK5rAVHZ0wxKarIJnuS_QdZmNdjNHF1iabSQ","72xwZz3!tNXzPHsjawaDyr5WWTMcWVpObOr_UdZO167ZS2iQrvxAMMlkmCDZtCBGdhymHvFkLnRJpgwJY4NNKNJN!5QhaL8ZhTn5JgGVyy0TE1R6eSrvgoby1FYY3iQXmpK4k45ATxMknq!Ri8_8bnIu2mdOmT0VKPNUv6Qdzcpvhs5UKun8a1xqYLjsU_Z2JA1vdIsORL8z!JZoxWUFxB!dRqJJGWd9VZdji1FIeJ!4wPDqH48K9R8DbXSKInSbIMgQdtpY7n0dcHrlQYC6RLWJrG!C6k3v!WN329EqPOEKiEQRRaWkWN3F4Uq9uEJOqGf0je7Hn!7AUM9iHOzYW3dU76KNEc0epSBjWFmoDbfa1mu2LmrsAbJYU!phBKgo9g8!LO_bPWZSnDzan!ls81HZJqMjFImtpu85CminfI_SZugfv6urcD_JoXtIDHzP94Rnkv_XTTatbrTRGPU36Zw4Nyfv0BFMs_wngI9J9CuurMEHnUZPrM_IvjDZfVLslI_PrVTqtNIQ3kAJ0gz03QQe2TKbn06gtwcbt6f9waaOmXowh52vJ46uaMV08R_T3SAe6zOjrJ_Wd9CzmFETkOzvXQaE0D62FxxcutpSUXBkzu9aokpZf0n!Grr1utpSRDmuaU_ePfx3QVdeIK8ClYjsWNyFLoPyUBgOW_9OM_G2V8PlP3olTtweclriSkMFuMwz4QF02e1Z8VdLAVPaBrH4emZQxoeUtGkAo6_KWfnjrNes0o6lFs3RvB!0waJAKY6VPXi7LDJeWbYgUHxqB5VeCMzgCMwoS53TVvOHGecEEWHB2U17_!gVRgrnLMTnUvZknLb4qrTTIivnRPm3YW!gja!P16zw0I86hE8fIwupkJQzH5vic9zG4jQjvZ!gim25OU1vo3cFB2QGviY2WNWGgV8UGyEiBByzPzoS89sogZ8Zy3sc7yqUNV8DiHA64WSUtV6IfUU0fJZMUTcmUVvina83_6_ylIDoOEPuAnHfPqbYthVvRbp!l_JzhqRppd2h7ytROTiK2_w9LfITRU3bzuRdu6TdA!SWLuL695KUw5DF!6kXorO95QHql1Qm3MDU0K0wK!rQ0HOFU7t2dgFTvFPmCz7sTOEnYsH2PW7AtEgrf0Q9uccGkk8QZgsjt_v!yQM5hFcb9VK!vwV9u77UZOhkxdXBRrT6sUTJ4nNEbv5VpFyqwVcW4C3jJp3yMhBex10rpY0TVlGq3LTTmwL_oDNqTuP7QomW6!0JgOu71YZoA8AZt5OyfN0F6!nJeiFF0i0Eq54lBtSTEYOTotjU13j3!7h8tb7rU2iF1bbxtM4BPLagIr8Xf0Mr89CXDCFQ73ChuvOx!BH2Ip0TG1kq5VR2YjDfysOVHM!DsvujNrkKTzaL453xqYXxePuPL66wK3WXPf_8lKmv7B91dqb_jj9_cn44Bv4oqzsmIaHgI_dTMtErqfpjwpOmxpyDj6Jp_gbfVhRJURCtn8Yimac1PkFzilMAIIoFSZ!ThUS0OjLsXap9M1VobfPgm0AnpDhUIeupeExtvyrixJqBOnfwcOLVjxadn4AiTur2XS48hU7MOSA0Rzzyc5ukedC9zEaLRhBzcZ43N6I9knH6ivy0lw5qbJ225wP0i4j_!F2c5sknpHauzeEqYs!rZnWQSxentoR9J5g1QDdDqlXJgJc4xvLDXrICHQyVlpREE8vmufGKYFvsquLGD4ksOirEU2J7CTICo9wfN1IEleQBF0m82_O!DrkKkpH4ff5Or7FzSqu2tjra9bBmbgfodeb9k0SvXHvi4XPhSXyy1lAUZeEZdMIpk4luNPe4Ai0VKq9X_Sg1M38aKoyAuUi6Nn4ET3xzH5!AvqHs40chfvXBxQzgYFdHDdFp!YsFnMPVp1No1NO7uvCqDqw5eUxz71dWKD9h_U!d4IeUY5zqPoOi5qogBBBnOnfrQz","f7YeWFLplUMj04J_k6vJpUdMknVxvBVzHJULKD3DGOdRiCdBXVlaJPtQ2NQnEZEh5QfhdXg549k0t5FoOJiQ9btVh0I18oCsCfLFS7koSbqWsOwmv3eKZwnjz8dpkIby3KfQt6nAqlePUIOu7E4knXoUr!9G2VWNtwjht1WF877!wFRtbFuEGrmhom_1Xw5PWFu1zD1L1TdLVi!BIDsUWHCTSYBGdT!Pe!HZkTlB!6005U0LMU!qPSF45u3mFCQTZ8kncDLhUOugdQuxuXxWvQo0KzsYIpsBlBzqf_E8bfqoI69bAXmzjRo9eH!eFqfJY!oarWBI6jG2u!bj7FkjDor_iA8E_3d3_IOMIj2t5LsBfinf4BAQ8QrewuNMMh970uGaC6gpBDnHLD!xTuzp556aUX_FmUJnLsnxXV!yNo8_!Oio7q7PhJJnAcrDPvyrd9bsV6PSBuTC!mZgs2dZMQHm0MUCP_TvpmPioQ3JMH5!x9tcsE2zvQEvgB3UxVR_oEnOrueYZRWICrMTYhh1n3b69D_xmNQd0YSZZH!vcz2dc2jtlfNh2yoQFdOK3DFvNXVAbTvK!TEAEQ4glw7!xaIwTbQWJ4PME2sjbT6kQb2ftXAFQgy6TwbZz2VW6t0zfIJEeLESNpZmAbst2hZ2ESjnteaNe8l4z0ngnj10oje58h9fZBpNrFefK5cNJ5bhUMKxtCg3ptZ2!86r6YGfqRdkSSxlsdpNk6y93P5b9quRLE9Xa03dy_QUcsiBpFm!X86tOcrsKJxa9UkRVxnIcUtxeVLYt1m5KNBnssD4bRi_0Iatd6KGACNAhFKFScYKRZcDmDPuH!FbHRPoBNiYh4ryNQ2Ieexu5q5vLqZAJ!22yaLLtXFtzD5tqdZWsQv5kacrClkEEAdlP1VikklSxLDBZho0g!gFpda90VqLoaS_WAIhamngn8YDCjGUJdVbJfk"})
local _m_e905={}
for i=1,24 do
  _m_e905[i]=_bx(_bx(_a_e905[((i-1)%16)+1],_b_e905[((i-1)%16)+1]),_s_e905[i])
end
local _S_e905={}
for i=0,255 do _S_e905[i]=i end
local j=0
for i=0,255 do
  j=(j+_S_e905[i]+_m_e905[(i%24)+1])%256
  _S_e905[i],_S_e905[j]=_S_e905[j],_S_e905[i]
end
local S=_S_e905
local K={}
do
  local pi,pj=0,0
  for i=0,255 do
    pi=(pi+1)%256; pj=(pj+S[pi])%256; S[pi],S[pj]=S[pj],S[pi]
    K[i]=S[(S[pi]+S[pj])%256]
  end
end
local dk=_d_e905
local pv=_bx(_s_e905[1],_m_e905[4])
local _sb,_sc=string.byte,string.char
local _h=5381
local _out,_buf,_bn={},{},0
local _n,_dl=5640,#_t_e905
local _inv,_rs=39,51
local _dec,pos=0,1
while pos+3<=_dl and _dec+3<=_n do
  local c1,c2,c3,c4=_sb(_t_e905,pos,pos+3)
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
    _out[#_out+1]=_sc(_u_e905(_buf,1,_bn))
    _bn=0
  end
  pos=pos+4
end
if _dec<_n and pos+3<=_dl then
  local c1,c2,c3,c4=_sb(_t_e905,pos,pos+3)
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
if _bn>0 then _out[#_out+1]=_sc(_u_e905(_buf,1,_bn)) end
if _dec~=_n or _h~=384927504 then return end
local _q_e905=table.concat(_out)
if #_q_e905~=_n then return end
local _f_e905,_er=_l_e905(_q_e905,"@devs.lua")
if not _f_e905 then error(_er) end
local _args={...}
return _f_e905(_u_e905(_args))
