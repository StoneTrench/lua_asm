local M={}
for i=1,128 do M[i]=0 end
local rip,rsp,rbp,rax,rbx,r15=0,127,127,0,0,0
local H=true
local ERR_MREAD="memory access violation, pointer was outside the bounds of the memory: "
local f2S=tostring
local fe=error
 while H do 
	 while true do 
		if 7==rip then 
		rbx=2  if rax <rbx  then  rip=42  break  end  rip = 15 
		 elseif 42==rip then 
		r15=rax rsp=rbp rip=M[rsp+2] rbp=M[rsp+3] rsp=rsp +2  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end  break  elseif 23==rip then 
		rax=M[rsp+2] rsp=rsp +1  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end  M[rsp+1]=r15 rsp=rsp -1  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end rbx=1 rax=rax -rbx   M[rsp+1]=rbp  M[rsp+0]=36 rsp=rsp -2  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end rbp=rsp rip=7  break  elseif 36==rip then 
		rax=M[rsp+2] rsp=rsp +1  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end r15=r15 +rax  rsp=rbp rip=M[rsp+2] rbp=M[rsp+3] rsp=rsp +2  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end  break  elseif 15==rip then 
		 M[rsp+1]=rax rsp=rsp -1  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end rax=rax -rbx   M[rsp+1]=rbp  M[rsp+0]=23 rsp=rsp -2  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end rbp=rsp rip=7  break  elseif 6==rip then 
		 H=false break  elseif 0==rip then 
		rax=4  M[rsp+1]=rbp  M[rsp+0]=6 rsp=rsp -2  if 0>rsp+0 or 128<=rsp+0 then fe(ERR_MREAD..f2S(rsp))end rbp=rsp rip=7  break  else fe("invalid jump occured, cannot find label for: "..rip) end 
		break
		 end 
	 end 