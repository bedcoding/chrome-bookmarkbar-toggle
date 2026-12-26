// 확장 아이콘을 누르면 컴퓨터에 설치된 도우미에게 북마크바 단축키를 눌러 달라고 요청한다.
// 단축키는 맥에서 Cmd+Shift+B, 윈도우에서 Ctrl+Shift+B다.
// Chrome 확장 API에는 북마크바 표시 여부를 바꾸는 기능이 없어서 도우미를 거친다.

// mac/install.sh와 windows/install.ps1이 Chrome에 등록하는 네이티브 호스트 이름과 같아야 한다.
const HOST_NAME = 'local.bookmarkbar_toggle';
const TITLE = '북마크바 숨기기/표시';

const HOST_ERRORS = {
  // 맥 도우미만 보낸다.
  accessibility:
    '손쉬운 사용 권한이 필요합니다. 시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용에서 BookmarkBarToggle(없으면 Google Chrome)을 켠 뒤 다시 누르세요.',
  // 윈도우 도우미만 보낸다.
  not_chrome_foreground:
    '크롬 창이 맨 앞에 있지 않아서 키를 누르지 않았습니다. 크롬 창을 한 번 클릭한 뒤 다시 누르세요.',
  event_failed: '키 입력을 만들지 못했습니다. 다시 눌러 보세요.',
};

chrome.action.onClicked.addListener(async () => {
  try {
    const res = await chrome.runtime.sendNativeMessage(HOST_NAME, { cmd: 'toggle' });
    if (res?.ok) {
      await clearError();
    } else {
      await showError(HOST_ERRORS[res?.error] ?? `도우미가 알 수 없는 응답을 보냈습니다: ${JSON.stringify(res)}`);
    }
  } catch (err) {
    await showError(await describeLaunchError(err));
  }
});

// Chrome이 도우미를 실행하지 못했을 때의 오류 문구를 읽을 수 있는 안내로 바꾼다.
async function describeLaunchError(err) {
  const msg = String(err?.message ?? err);
  if (msg.includes('not found')) {
    const { os } = await chrome.runtime.getPlatformInfo();
    const installer = os === 'win' ? 'windows 폴더의 install.cmd' : 'mac 폴더의 install.sh';
    return `도우미가 등록되어 있지 않습니다. ${installer}를 실행한 뒤 다시 누르세요.`;
  }
  if (msg.includes('forbidden')) {
    return '도우미가 이 확장을 허용하지 않습니다. 확장 ID가 설치 스크립트의 값과 같은지, chrome://policy에서 네이티브 메시징이 막혀 있지 않은지 확인하세요.';
  }
  return `도우미 실행 실패: ${msg}`;
}

// 실패하면 아이콘에 빨간 !를 붙이고, 마우스를 올렸을 때 원인이 보이게 한다.
async function showError(text) {
  await chrome.action.setBadgeBackgroundColor({ color: '#d93025' });
  await chrome.action.setBadgeText({ text: '!' });
  await chrome.action.setTitle({ title: `${TITLE}\n\n${text}` });
}

async function clearError() {
  await chrome.action.setBadgeText({ text: '' });
  await chrome.action.setTitle({ title: TITLE });
}
