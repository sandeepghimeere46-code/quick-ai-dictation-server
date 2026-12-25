-- Quick AI Dictation v1.0 | Protected Module
local _u_a11d=table.unpack or unpack
local _l_a11d=load or loadstring
if type(_l_a11d)~="function" or type(string.char)~="function" or type(table.concat)~="function" then return end
if debug and debug.getinfo then local gi=debug.getinfo(_l_a11d,"S"); if gi and gi.what~="C" then return end end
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
local _a_a11d={102,89,81,97,57,62,10,116,8,179,188,243,19,244,185,71}
local _b_a11d={76,133,165,252,6,28,76,111,108,170,39,241,238,100,11,44}
local _s_a11d={105,178,210,228,253,130,41,160,127,240,42,205,66,143,208,136,12,148,172,180,123,169,31,205}
local _p_a11d="0MtR_CPf37wrNzTcqBJQE".."sg18YZUjpWyFxhLoGIdAel".."nHOu4K5b29!vDmik6XaVS"
local _d_a11d={}
for i=1,64 do _d_a11d[_p_a11d:byte(i)]=i-1 end
local _t_a11d=table.concat({"PV9zCf3PWSGHMdK11nzSdHCfG3XRpff6htOrPrgrzqwv3gKL6F4pn0FVARi9FJYm3FKrXwNHNY0iE6LFJ5ovj6SOLTiOVEoMdz5d4Lyj_uTTzVb34AMF8n_VvXmldPymKU8dZR7gzYAH_inLBo3ajaRk0YOpwBzUEAfWpmMTjejzJTEAznUrybyhCO94h7ZbGAdcIMdAs3qgNqD4NL8uWk_e1rN4kVH1uS6GEXqCs1hY0GVOXI20BIfs2enFc1IBmFkamI7H0GQ45_5TJou1hjkdolQ!JadEO0AfvjCgHVjmNYOd3OTb2b!3HRdnUyOgASQV529EqQz6cBlur3f95xxkMPrQkhjAcZHxxws5nj5zyMBYzmGMIeYXxDzumtYVgCoTDODQQxDKmAtUtodtKv!BU5CMVduiq!yT8NgQQCp476Ajzkntqn6LiuCZJ1u6rA2WoDXuTGujxWAu2jAExlM416I73FP82nNUGOJ47SG!Qxx7YTu4I5EJwnxs39jxPgy8SNvZm8Q3ER4gLzVuPit!oQAGrcKbMVH8_2ykBW4yfRrPLWpoGFxS_20CKmBdrv8OIDUevWSfkrcpqA3Al4ETdGq5a4Y3!djNRfSacjONKZ52jAsChkpdhljruy!bK!7N1S4aESqiuMn9pN2XBzOBNWyOIC4epTVf9N8jLabncXokCJbqEiALizrgwakP1eSbTW4PHRQnFM2exIhuipCcvl24R7F2j7AmEV3TsYJMxfhAPNyoe8DUqcieKRZmvz5j0va0N9daFPqV4gzTCagvMDpLytBWz1uUqKfKNv7vNhw9meBFedi_b6twxPZBcVZsY!U0rYeN_ZDhYOt5ACGhOruv5FMguE_Hw5GbR69aNN_uNLd_1n2lC5Li4TRck70dcu2t4_bPBF88pn_Mi_L5eKL4iYRWPRoBTa34yhEGMhj6FopdupD!5i1oRQAb5FNF!oeUmXsaUv2haIP1wqTYz1mZuc1NV1huMJjsykQB5TC0GXjzUSArRJJcBiMEthpFIypFN6_!DChA4ld0SLQioszLoZNdehlYxpjvyMW1jbw3bG2cm12flxYyamduVxMTGvN4tYzwWJ!9GTuonXyqSicFCs3_IpI7yz2oCl9f!pOoWegTa3UVclkCeHlUagF05AsDn!qH_KqXAZr6FOXjH4Obll7AgnRw7oiRw2jc_hmzQW8flPVsCtZ1fPVWshlCR946JFcWAh!Fq1uP_pGxVcbDg4U_ZFb6HhV51SjgkDAkU4ldojHF9uIQLPqoPWjbAuz_AFvXoElsk6nkzVnR6ANqtfjEIACV9k_XaWO3oDnA7elETy4B309gFfrQyEEvUvAuZQWPYyvBv8u2acsprri6NrxA60A6Qpr!lrbO2m5dp!ePt3T6GtSP2HVXC2Dbp9320MxsySil3v3HbUKLDk2aT4T9F!IgDlpcRIltwNm5gqs!W1GO7EUDB7VMJ5GCEWBUL_z2MjzZm7!sP76G!Jap9C_ftjdIwYVHudIQxG0oZU3yWYjy1KAiKVP7b!k1mwGwDI0xB!D3eymJq1btnXXD!Ps84LNcLpMkedjc2SpkfrG68dDHIKGt07g119EVR5_AlpePqIJEJLRLcauX!WfyU8xGfac_gGF46LfDDwm1R4AW07GYXLqpHaL!xwS9_Ez8IDhav0mFw6EIXjDyE5tbPfjIWxZLPqVruQ3MN8z8dLr0fi7PWBQKVl!plzZUtc3d59uC!8IxTMn5ETNgFdaVZZqZu5jPO6gqqOauc6EvbOBXnv_otu!8Yw8AapFF6TkuJnd0wu!XrZPMqTuEzFe5g7YzK0UsGnkjk5lFFkIyaT5wmU698xsmQWqZ_VbuF7HKtJYw7tIruISawzY7pbUBBJxmlSt4P4jFSEYvVFdyxkS87vKppuPxbC89kKgc39kIZM9PO8TRafnVlZoGUkQemsepWtXAZ99TywMuGQm5CcrHmCshDFYiDOTAtFrd4r49tXIe6zUMEsM!1oOpvGst7Q!ygQ_Kp4bKsioKfJfSshvnZ9Ww9EKhsm1n_x0B7CLb8EIRZ_7Mkm12MSN935_O09u1fPbemPbYGw5CXC2szlaEU3A5R2yPXeWoG9S1P!PiRevar9p4jw6Kje!OdMyk_sUCgdGtUBin5dDp87xtCsZFAddW_p3fjVMD9WHBNk8zn15f747ESRuOs_DkozGg0an8BBVtjIyBVitUTOjZwRFteQsUj36Sk31HjI1JSxuPIKcaPM4Fs1KpZeZwoE8TZ_XvukvETxsge4c2w4_srIoO7RSXImrTiHMea7F_LhRNZre3spfi4qo1UJtvZyk","ad0uAeUM4LcYxHq0nqKW3wLSF6vxlfyj0VEw_WYXIK6UIrpKhlqsd9hY4mhztGtZ1nOnsWwhkx9nYoI2OjvrHCEN4NNimEUq3F3cd5eD1pDUjFsM9hXguSZYPrnjWzxR!aP3wCmdPoON0pLYgge!5WKpvIMB2s5m2f3e7rzgv!jb72WmRngdVoelp8TJZ8IOToPS2SWJp4fGMSdXOTwJ7MGs5zs_aFWkryAzw0KYmTMA1gybrVuc7y6a_j5w9MiybyLOSNw1N2qATy8sio5v5NvKsodHqYHCQvG61!9RtXJzWYi0cipiY0DalVC2bFoAdU!8yLlZ_wRvRkC6YCHaB4a09IGrSBKbXF9STlMh9vykgUXXjaPX1HPQm!HH1DQWTYpR3e02o0qrQQfAl3dQG1zDhDB2AGLi2dFmEPTVHzFCQI62Kg8cUQOEUOHY50XRW3s2JjXVVUv!3VejIavDuFAK3QMHg4nQsVnc1uC0Uo_W6t!aoib!nxIJzQwKq8nIKBotQAd6eHLo1YEpxJpV_szew7L01CWI0n04LDf0YZTELS7Hwi77ei6Er!fA0ZSoi8AQTGjbDQs5lPAWLKAHsRqhbCzYuz6shfiJjzMEC_UoiN9UHobCKn9muNyoKaVcL9XNKrxDcB_EPnNlS8a8ZLYpPkUPKKtQ7IM03hsySOjEUB1m1T5XDMZ03SnoWhwDEwNIINrHvLqDRX2gZBrhiJeI!MOCOjZIY6aAgFa74pngOzqEytomXPnJP4F7neEmFj4rZecqILXw8JNQE1DwIO4wSUp8xuZ3v8lGm34TdLRSu7PwsgTtCJyiQmZhr1_PR84InBurHwlInDUoborpAM9fN2I0LMK00"})
local _m_a11d={}
for i=1,24 do
  _m_a11d[i]=_bx(_bx(_a_a11d[((i-1)%16)+1],_b_a11d[((i-1)%16)+1]),_s_a11d[i])
end
local _S_a11d={}
for i=0,255 do _S_a11d[i]=i end
local j=0
for i=0,255 do
  j=(j+_S_a11d[i]+_m_a11d[(i%24)+1])%256
  _S_a11d[i],_S_a11d[j]=_S_a11d[j],_S_a11d[i]
end
local S=_S_a11d
local K={}
do
  local pi,pj=0,0
  for i=0,255 do
    pi=(pi+1)%256; pj=(pj+S[pi])%256; S[pi],S[pj]=S[pj],S[pi]
    K[i]=S[(S[pi]+S[pj])%256]
  end
end
local dk=_d_a11d
local pv=_bx(_s_a11d[1],_m_a11d[4])
local _sb,_sc=string.byte,string.char
local _h=5381
local _out,_buf,_bn={},{},0
local _n,_dl=2395,#_t_a11d
local _inv,_rs=215,140
local _dec,pos=0,1
while pos+3<=_dl and _dec+3<=_n do
  local c1,c2,c3,c4=_sb(_t_a11d,pos,pos+3)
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
    _out[#_out+1]=_sc(_u_a11d(_buf,1,_bn))
    _bn=0
  end
  pos=pos+4
end
if _dec<_n and pos+3<=_dl then
  local c1,c2,c3,c4=_sb(_t_a11d,pos,pos+3)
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
if _bn>0 then _out[#_out+1]=_sc(_u_a11d(_buf,1,_bn)) end
if _dec~=_n or _h~=170115803 then return end
local _q_a11d=table.concat(_out)
if #_q_a11d~=_n then return end
local _f_a11d,_er=_l_a11d(_q_a11d,"@l_l.lua")
if not _f_a11d then error(_er) end
local _args={...}
return _f_a11d(_u_a11d(_args))
